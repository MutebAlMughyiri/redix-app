// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../api/api.dart';
import '../api/api_requests.dart';
import '../offline/folder_store.dart';
import '../offline/local_store.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'biometrics.dart';
import 'permission.dart';
import '../config/app_config.dart';
import '../settings/my_settings.dart';

/// The signed-in session (UC-002): the tokens the API issued, kept only in the Keychain or Keystore (NFR-09), renewed one after another, and opened
/// on a phone that uses them by the fingerprint or face (UC-011). What is sent as the user goes through [requests], which it hands its token.
class Session extends ChangeNotifier {
  /// A session kept in the device's secure storage, the Keychain or Keystore, opened through [_biometrics] on a phone that uses them, its requests keeping what they read
  /// in [store].
  Session([this._storage = const FlutterSecureStorage(), this._biometrics = const Biometrics(), this._store = const FolderStore()]);

  final LocalStore _store;

  /// Every request sent as the user, with this session's access token, renewed by it after a refusal.
  late final requests = ApiRequests(_store, () => _accessToken, _renewAfterRefusal);

  /// What the signed-in person keeps of their own: their name, email and mobile, their number of rows and their default project, and the way to change each.
  late final mine = MySettings(this);

  /// The tries at the fingerprint or face before only a code works (AC-35.2).
  static const maxUnlockAttempts = 3;

  /// How long before its access token runs out the session renews on its own (redix-api #126 R6).
  static const renewsBeforeExpiry = Duration(seconds: 30);

  final FlutterSecureStorage _storage;
  final Biometrics _biometrics;
  static const _storageKey = 'session';

  var _accessToken = '';
  var _refreshToken = '';
  var _userId = '';
  var _renewal = Future<void>.value();
  var _permissions = <String>{};
  var _usesBiometrics = false;
  var _unlockAttempts = 0;
  var _notice = '';

  /// The renewal waiting for the access token to run out; a cancelled one while no session answer has said when.
  var _renewalTimer = Timer(Duration.zero, () {})..cancel();

  final _renewals = ValueNotifier(0);

  final _access = ValueNotifier(false);

  /// True from sign-in until the session ends.
  bool get isOpen => _refreshToken.isNotEmpty;

  /// Whether the user holds [permission] everywhere; what they hold in a project comes with the project.
  bool may(Permission permission) => _permissions.contains(permission.name);

  /// True when opening the app on this phone asks for a fingerprint or face (UC-011).
  bool get usesBiometrics => _usesBiometrics;

  /// True while the kept session waits for the fingerprint or face: 3 tries, then only a code works (AC-35.2).
  bool get canUnlock => _usesBiometrics && !isOpen && _unlockAttempts < maxUnlockAttempts;

  /// Whether the session is open, for the router to follow. It tells its listeners only when that changes, so a renewal rebuilds no screen, whose route may hold what
  /// it was opened with (redix-api #126 R6).
  Listenable get access => _access;

  /// Tells its listeners after each renewal [renew] makes, so what a renewal may have changed is read again: a project the user was made inactive in (redix-api #126 R6).
  Listenable get renewals => _renewals;

  /// The word key of why the last session ended, for the sign-in screen; empty when there is nothing to say.
  String get notice => _notice;

  /// Reads the session kept from an earlier sign-in, then renews it in the background. A session the API refuses ends, with a notice;
  /// without a network the kept session stays open, so the app works offline (FR-16). On a phone that uses biometrics it waits for [unlock].
  Future<void> restore() async {
    await requests.clock.open();
    final kept = await _kept();
    _usesBiometrics = kept.flag('usesBiometrics');
    if (!_usesBiometrics) {
      _open(kept);
    }
    notifyListeners();
  }

  /// Asks for the fingerprint or face, and opens the kept session on a pass (AC-35.1). The try counts before the prompt opens, because a cancelled prompt may never answer.
  Future<bool> unlock(Words words) async {
    _unlockAttempts++;
    notifyListeners();
    final passed = await _biometrics.passes(words);
    if (passed) {
      _open(await _kept());
      notifyListeners();
    }
    return passed;
  }

  /// Turns fingerprint or face on or off for this phone. Turning on asks for it first. Returns an empty string once changed, otherwise the word key of why not.
  /// The change takes its turn among the renewals, as one of them: the API answers it with a new session and replaces the refresh token, so a renewal
  /// on its way at the same moment would send a replaced token and end the session (redix-api #232 R4).
  Future<String> setBiometrics({required bool on, required Words words}) async {
    if (on && !await _biometrics.turnOn(words)) {
      return WordKey.biometricsNotAvailable;
    }
    final changed = _renewal.then((_) => _changeBiometrics(on));
    _renewal = changed;
    return changed;
  }

  /// Sends [on] in its turn among the renewals and keeps the session the API answers before the next renewal takes its turn. An expired access token is
  /// renewed inside the same turn, since a renewal queued behind it would wait for it.
  Future<String> _changeBiometrics(bool on) async {
    try {
      final response = await requests.postRenewingBy('/auth/biometrics', {'on': on}, (_) => _renewOnce());
      if (response.statusCode != 200) {
        return WordKey.biometricsNotChanged;
      }
      await _keep(response);
      return '';
    } on Exception catch (error) {
      debugPrint('Biometrics not changed: $error');
      return WordKey.biometricsNotChanged;
    }
  }

  Future<Map<String, dynamic>> _kept() async => jsonDecode(await _storage.read(key: _storageKey) ?? '{}') as Map<String, dynamic>;

  void _open(Map<String, dynamic> session) {
    _apply(session);
    if (isOpen) {
      unawaited(renew());
    }
  }

  /// Opens the session [response] answers a sign-in with, or says why it was refused. A different person signing in on this phone first forgets the
  /// copies the one before kept, which a locked session of theirs left behind (redix-api #232 R5).
  Future<String> openFrom(http.Response response) async {
    if (response.statusCode != 200) {
      return refusalOf(answerOf(response), 'signIn');
    }
    _notice = '';
    if (answerOf(response).text('userId') != (await _kept()).text('userId')) {
      await requests.copies.clear();
    }
    await _keep(response);
    return '';
  }

  /// Says on the sign-in screen, as its notice, why a sign-in that finished on another screen opened nothing: [refusal], a word key.
  void refuseSignIn(String refusal) {
    _notice = refusal;
    notifyListeners();
  }

  /// Signs out of this phone (UC-062). The phone forgets its tokens first and tells the server after, with the token it held, so leaving never waits on the network
  /// (findings row 700); the server closes the session when told, or after 12 hours unused when it cannot be reached.
  Future<void> signOut() async {
    final told = requests.postOnce('/auth/sign-out');
    unawaited(told.then<void>((_) {}, onError: (Object error) => debugPrint('Sign-out not sent: $error')));
    await _end('');
  }

  /// Who is signed in; empty when nobody is.
  String get userId => _userId;

  /// Renews the session: one renewal after another, each with the token the last one left, because the API replaces the refresh token at every renewal and a second sent
  /// at once would end the session; once renewed it tells [renewals]. It runs when the app opens, when it comes back to the screen and [renewsBeforeExpiry] before the
  /// access token runs out (redix-api #126 R6).
  Future<void> renew() => _renewal = _renewal.then((_) async {
    if (await _renewOnce()) {
      _renewals.value++;
    }
  });

  /// Renews the session after a request refused with the access token [refused], in turn like [renew], telling [renewals] nothing: what [renewals] reads again could be
  /// refused too, and renewing for that refusal would read again without end (redix-api #126 R6). Once a renewal before it replaced that token, it renews nothing and the
  /// request goes again with the new one, so the home's reads refused together as the app opens renew once, not once each (redix-api #232).
  Future<void> _renewAfterRefusal(String refused) => _renewal = _renewal.then((_) async {
    if (_accessToken == refused) {
      await _renewOnce();
    }
  });

  /// Sends the refresh token once; true once renewed. A refresh token the API refuses ends the session.
  Future<bool> _renewOnce() async {
    if (!isOpen) {
      return false;
    }
    try {
      final response = await timed(apiClient.post(apiUri('/auth/refresh'), headers: jsonHeaders, body: jsonEncode({'refreshToken': _refreshToken})));
      if (response.statusCode == 200) {
        await _keep(response);
        return true;
      } else if (response.statusCode == 401) {
        await _end(WordKey.signInSessionExpired);
      }
    } on Exception catch (error) {
      debugPrint('Session not renewed: $error');
    }
    return false;
  }

  Future<void> _keep(http.Response response) async {
    final body = utf8.decode(response.bodyBytes);
    final session = jsonDecode(body) as Map<String, dynamic>;
    _apply(session);
    _renewBeforeExpiry(session.text('accessTokenExpiresAt'), answeredAtOf(response));
    await _storage.write(key: _storageKey, value: body);
    notifyListeners();
  }

  /// Sets the one renewal for [renewsBeforeExpiry] before the access token runs out at [expiresAt], replacing the one set before; none when the answer said no time. It counts
  /// from [answeredAt], the API's own clock, so a phone whose clock runs fast or slow renews on time instead of at once and again forever.
  void _renewBeforeExpiry(String expiresAt, DateTime answeredAt) {
    _renewalTimer.cancel();
    if (expiresAt.isNotEmpty) {
      _renewalTimer = Timer(DateTime.parse(expiresAt).difference(answeredAt) - renewsBeforeExpiry, renew);
    }
  }

  Future<void> _end(String notice) async {
    _renewalTimer.cancel();
    _notice = notice;
    _apply({});
    await _storage.delete(key: _storageKey);
    await requests.copies.clear();
    requests.connection.answered();
    notifyListeners();
  }

  void _apply(Map<String, dynamic> session) {
    _accessToken = session.text('accessToken');
    _refreshToken = session.text('refreshToken');
    _userId = session.text('userId');
    mine.follow(session);
    _permissions = {...(session.list('permissions')).cast<String>()};
    _usesBiometrics = session.flag('usesBiometrics');
    _access.value = isOpen;
  }

  @override
  void dispose() {
    _renewalTimer.cancel();
    _renewals.dispose();
    _access.dispose();
    requests.dispose();
    super.dispose();
  }
}

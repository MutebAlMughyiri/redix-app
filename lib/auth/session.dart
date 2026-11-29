// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:io' show FileSystemException, HttpDate;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../offline/folder_store.dart';
import '../offline/local_store.dart';
import 'server_clock.dart';
import '../words/words.dart';
import 'biometrics.dart';
import 'permission.dart';
import '../config/app_config.dart';
import '../users/person_rules.dart';
import 'email_code.dart';

/// The signed-in session (UC-002): the tokens the API issued, kept only in the Keychain or Keystore (NFR-09), and the one way to call the API as the user.
class Session extends ChangeNotifier {
  /// A session kept in the device's secure storage, the Keychain or Keystore, opened through [_biometrics] on a phone that uses them, with what it reads kept in [store].
  Session([this._storage = const FlutterSecureStorage(), this._biometrics = const Biometrics(), this.store = const FolderStore()]);

  /// What this phone keeps of what it read, and of what waits to be sent.
  final LocalStore store;

  /// The server's clock as the phone knows it, learned from every answer (redix-app #107, D2).
  late final clock = ServerClock(store);

  /// The tries at the fingerprint or face before only the password works (AC-35.2).
  static const maxUnlockAttempts = 3;

  /// How long before its access token runs out the session renews on its own (redix-api #126 R6).
  static const renewsBeforeExpiry = Duration(seconds: 30);

  final FlutterSecureStorage _storage;
  final Biometrics _biometrics;
  static const _storageKey = 'session';
  /// Where the phone keeps, while Google's page is open, the verifier only it holds (redix-api #188 R8).
  static const _googleVerifierKey = 'googleVerifier';
  static const _copies = 'copies';

  /// Where each kept copy's moment is kept, by the same path: when the API answered it, as an HTTP date.
  static const _copyMoments = 'copyMoments';

  var _accessToken = '';
  var _refreshToken = '';
  var _userId = '';
  var _username = '';
  var _displayName = '';
  var _email = '';
  var _renewal = Future<void>.value();
  var _sending = Future<void>.value();
  var _mustChangePassword = false;
  var _permissions = <String>{};
  var _defaultProjectId = '';
  var _usesBiometrics = false;
  var _unlockAttempts = 0;
  var _notice = '';

  /// The renewal waiting for the access token to run out; a cancelled one while no session answer has said when.
  var _renewalTimer = Timer(Duration.zero, () {})..cancel();

  final _renewals = ValueNotifier(0);

  final _access = ValueNotifier((isOpen: false, mustChangePassword: false));

  /// True from sign-in until the session ends.
  bool get isOpen => _refreshToken.isNotEmpty;

  /// True while the password is a temporary one that must be changed before anything else (UC-003).
  bool get mustChangePassword => _mustChangePassword;

  /// Whether the user holds [permission] everywhere; what they hold in a project comes with the project.
  bool may(Permission permission) => _permissions.contains(permission.name);

  /// The project sign-in opens directly, skipping the list (AC-37.1); empty when none, or when they can no longer read it (AC-37.2).
  String get defaultProjectId => _defaultProjectId;

  /// True when opening the app on this phone asks for a fingerprint or face (UC-011).
  bool get usesBiometrics => _usesBiometrics;

  /// True while the kept session waits for the fingerprint or face: 3 tries, then only the password works (AC-35.2).
  bool get canUnlock => _usesBiometrics && !isOpen && _unlockAttempts < maxUnlockAttempts;

  /// Makes [projectId] the default project, which sign-in opens directly. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> setDefaultProject(String projectId) => _changeDefault(() => post('/projects/$projectId/default', {}));

  /// Clears the default project. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> removeDefaultProject() => _changeDefault(() => delete('/projects/default'));

  Future<String> _changeDefault(Future<http.Response> Function() send) async {
    try {
      final response = await send();
      if (response.statusCode >= 300) {
        return refusalOf(answerOf(response), 'projects');
      }
      await renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Default project not changed: $error');
      return 'projects.noConnection';
    }
  }

  /// What the session lets the screens reach, for the router to follow: whether it is open, and whether its password must change first. It tells its listeners only
  /// when one of them changes, so a renewal rebuilds no screen, whose route may hold what it was opened with (redix-api #126 R6).
  Listenable get access => _access;

  /// Tells its listeners after each renewal [renew] makes, so what a renewal may have changed is read again: a project the user was made inactive in (redix-api #126 R6).
  Listenable get renewals => _renewals;

  /// The word key of why the last session ended, for the sign-in screen; empty when there is nothing to say.
  String get notice => _notice;

  /// Reads the session kept from an earlier sign-in, then renews it in the background. A session the API refuses ends, with a notice;
  /// without a network the kept session stays open, so the app works offline (FR-16). On a phone that uses biometrics it waits for [unlock].
  Future<void> restore() async {
    await clock.open();
    final kept = await _kept();
    _usesBiometrics = kept['usesBiometrics'] as bool? ?? false;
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
  Future<String> setBiometrics({required bool on, required Words words}) async {
    if (on && !await _biometrics.turnOn(words)) {
      return 'biometrics.notAvailable';
    }
    try {
      final response = await post('/auth/biometrics', {'on': on});
      if (response.statusCode != 200) {
        return 'biometrics.notChanged';
      }
      await _keep(response);
      return '';
    } on Exception catch (error) {
      debugPrint('Biometrics not changed: $error');
      return 'biometrics.notChanged';
    }
  }

  Future<Map<String, dynamic>> _kept() async => jsonDecode(await _storage.read(key: _storageKey) ?? '{}') as Map<String, dynamic>;

  void _open(Map<String, dynamic> session) {
    _apply(session);
    if (isOpen) {
      unawaited(renew());
    }
  }

  /// Signs in with [username] and [password] (FR-01). Returns an empty string once the session is open, otherwise the word key of the
  /// refusal: `signIn.invalidCredentials`, `signIn.accountLocked` or `signIn.noConnection`. An empty username or password is refused here first, as the API refuses it
  /// (redix-api #107 R2).
  Future<String> signIn(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return 'signIn.invalidCredentials';
    }
    try {
      final response = await timed(http.post(apiUri('/auth/sign-in'), headers: jsonHeaders, body: jsonEncode({'username': username, 'password': password})));
      if (response.statusCode != 200) {
        return refusalOf(answerOf(response), 'signIn');
      }
      _notice = '';
      await _keep(response);
      return '';
    } on Exception catch (error) {
      debugPrint('Sign-in failed: $error');
      return 'signIn.noConnection';
    }
  }

  /// Opens Google's page in the phone's browser, in [language], to sign in with a Google account (redix-api #188 R1, R3): the phone keeps a verifier only it holds and
  /// sends REDIX its S256 challenge, so a code another app catches from the way back opens nothing (R8).
  Future<void> beginGoogleSignIn(String language) async {
    final random = Random.secure();
    final verifier = base64Url.encode([for (var i = 0; i < 32; i++) random.nextInt(256)]).replaceAll('=', '');
    await _storage.write(key: _googleVerifierKey, value: verifier);
    final challenge = base64Url.encode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', '');
    final start = apiUri('/auth/google/start').replace(queryParameters: {'app': appLinkScheme, 'challenge': challenge, 'language': language});
    await launchUrl(start, mode: LaunchMode.externalApplication);
  }

  /// Finishes signing in with Google from [link], the app's own link REDIX's page after Google sent the phone to: the code it brought, traded with the verifier
  /// [beginGoogleSignIn] kept, which is spent either way (R8). A refusal becomes the sign-in screen's notice: `signIn.googleNoAccount`, `signIn.googleFailed`,
  /// `signIn.accountLocked` or `signIn.noConnection`.
  Future<void> finishGoogleSignIn(Uri link) async {
    final verifier = await _storage.read(key: _googleVerifierKey) ?? '';
    await _storage.delete(key: _googleVerifierKey);
    final refusal = await _tradeGoogleCode(link.queryParameters, verifier);
    if (refusal.isNotEmpty) {
      _notice = refusal;
      notifyListeners();
    }
  }

  Future<String> _tradeGoogleCode(Map<String, String> brought, String verifier) async {
    if (brought['refusal'] == 'googleNoAccount') {
      return 'signIn.googleNoAccount';
    }
    if (verifier.isEmpty || !brought.containsKey('code')) {
      return 'signIn.googleFailed';
    }
    try {
      final body = jsonEncode({'userId': brought['user'], 'code': brought['code'], 'verifier': verifier});
      final response = await timed(http.post(apiUri('/auth/google/finish'), headers: jsonHeaders, body: body));
      if (response.statusCode != 200) {
        return refusalOf(answerOf(response), 'signIn');
      }
      _notice = '';
      await _keep(response);
      return '';
    } on Exception catch (error) {
      debugPrint('Google sign-in not finished: $error');
      return 'signIn.noConnection';
    }
  }

  /// Signs out of this phone (UC-062). The phone forgets its tokens whatever the server answers, so leaving always works; the server closes
  /// the session now, or after 12 hours unused when it cannot be reached.
  Future<void> signOut() async {
    try {
      await post('/auth/sign-out', {});
    } on Exception catch (error) {
      debugPrint('Sign-out not sent: $error');
    }
    await _end('');
  }

  /// Replaces the password (UC-003): ends the forced change of a temporary one and signs out the user's other phones. Returns an empty string
  /// once changed, otherwise the word key of the refusal: `changePassword.invalidCredentials`, `changePassword.accountLocked`,
  /// `changePassword.weakPassword` or `changePassword.noConnection`. A new password the policy refuses, or the current one again, is refused here first (redix-api #107 R2);
  /// a wrong current one only the API knows.
  Future<String> changePassword(String currentPassword, String newPassword) async {
    if (!keepsPasswordPolicy(newPassword, _username) || newPassword == currentPassword) {
      return 'changePassword.weakPassword';
    }
    try {
      final response = await post('/auth/change-password', {'currentPassword': currentPassword, 'newPassword': newPassword});
      if (response.statusCode != 200) {
        return refusalOf(answerOf(response), 'changePassword');
      }
      await _keep(response);
      return '';
    } on Exception catch (error) {
      debugPrint('Password not changed: $error');
      return 'changePassword.noConnection';
    }
  }

  /// Who is signed in; empty when nobody is.
  String get userId => _userId;

  /// The name they sign in with; empty when nobody is.
  String get username => _username;

  /// Their name as it shows on entries; empty when nobody is.
  String get displayName => _displayName;

  /// Their email, which Settings shows under «بريدي» (redix-api #127, AC-56.1); empty while none is set.
  String get email => _email;

  /// Asks for a code to [email], the new address typed in Settings › «بريدي» (redix-api #127, AC-56.1), in [language], the phone's (AC-02.10); the email stays as it was until the
  /// code is entered. Returns an empty string once sent, otherwise the word key of the refusal: `users.emailInvalid`, `users.emailTaken`, `auth.tooManyRequests` or `users.noConnection`.
  /// An email that cannot be an address is refused here first (redix-api #107 R2).
  Future<String> askEmailCode(String email, String language) async {
    if (refusalOfEmail(email).isNotEmpty) {
      return 'users.${refusalOfEmail(email)}';
    }
    try {
      final response = await post('/me/email', {'email': email}, language: language);
      return response.statusCode < 300 ? '' : refusalIn(response, 'users');
    } on Exception catch (error) {
      debugPrint('Email code not asked: $error');
      return 'users.noConnection';
    }
  }

  /// Makes the address the last code went to the user's email once [code] is entered (redix-api #127, AC-56.1), then renews the session, which says it. Returns an empty string once
  /// made, otherwise the word key of the refusal: `auth.codeWrong`, `users.emailTaken` or `users.noConnection`, the word the first step says too.
  /// A code that cannot be right is refused here first, spending none of the API's tries; one typed in Arabic digits is sent in Western digits (redix-api #107 R2).
  Future<String> confirmEmail(String typedCode) async {
    final code = codeAsSent(typedCode);
    if (refusalOfCode(code).isNotEmpty) {
      return refusalOfCode(code);
    }
    try {
      final response = await post('/me/email/confirm', {'code': code});
      if (response.statusCode >= 300) {
        return response.statusCode == 409 ? 'users.emailTaken' : refusalOf(answerOf(response), 'auth');
      }
      await renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Email not confirmed: $error');
      return 'users.noConnection';
    }
  }

  /// Reads the API [path] as the signed-in user, renewing an expired access token like [post]. A list read is kept unless it searches ([keepsCopyOf]), and without a
  /// network the kept copy answers (FR-16),
  /// dated when it was read, so what shows it can say how old it is.
  Future<http.Response> get(String path) async {
    final http.Response response;
    try {
      response = await read(path);
    } on Exception {
      final copy = await copyOf(path);
      if (copy.isEmpty) {
        rethrow;
      }
      final moment = await store.read(_copyMoments, path);
      return http.Response.bytes(utf8.encode(copy), 200, headers: {if (moment.isNotEmpty) 'date': moment});
    }
    if (response.statusCode == 200 && (response.headers['content-type'] ?? 'application/json').contains('json') && keepsCopyOf(path)) {
      await keepCopy(path, utf8.decode(response.bodyBytes));
    }
    return response;
  }

  /// Whether a read of [path] is kept for when the network is gone: a screen's own read, its query asking nothing but how many (`take`) and the first page (`before=0`),
  /// a value left empty asking nothing. A search - a text, a kind, a status, a person, a period, a chosen thing - is not kept, so the phone keeps the size of the project, not
  /// every search it made, and a search with no network says it needs one (the owner, 24 Nov 2026, redix-api findings row 403).
  static bool keepsCopyOf(String path) => Uri.parse(path).queryParametersAll.entries.every(
    (asked) => asked.key == 'take' || asked.value.every((value) => value.isEmpty || asked.key == 'before' && value == '0'),
  );

  /// Reads the API [path] and keeps nothing, waiting for a [file] as long as a file may take (UC-070). It waits for what was sent before it, so its answer already holds those changes.
  Future<http.Response> read(String path, {bool file = false}) async {
    await _sending;
    return _send(() => timed(http.get(apiUri(path), headers: _authorized), file: file));
  }

  /// Keeps [text] as what the API [path] answers now, until sign-out: an extra, so a copy the phone cannot keep - an address too long for a
  /// file name - leaves the answer as it was read (findings row 394).
  Future<void> keepCopy(String path, String text) async {
    try {
      await store.write(_copies, path, text);
      await store.write(_copyMoments, path, HttpDate.format(DateTime.now()));
    } on FileSystemException catch (error) {
      debugPrint('No copy kept of $path: $error');
    }
  }

  /// What the API [path] answered when last read; empty when it was not.
  Future<String> copyOf(String path) => store.read(_copies, path);

  /// Sends [body] as JSON to the API [path] as the signed-in user, asking for its words in [language] when one is named (redix-api #127). An expired access token is renewed
  /// once and the request sent again; a session the API refuses to renew ends.
  Future<http.Response> post(String path, Map<String, Object> body, {String language = ''}) => _remember(_send(() => timed(http.post(
    apiUri(path),
    headers: {...jsonHeaders, ..._authorized, if (language.isNotEmpty) 'Accept-Language': language},
    body: jsonEncode(body),
  ))));

  /// Sends [body] as JSON to the API [path] as a plain edit of what the path names (redix-api #98), renewing an expired access token like [post].
  Future<http.Response> put(String path, Map<String, Object> body) =>
      _remember(_send(() => timed(http.put(apiUri(path), headers: {...jsonHeaders, ..._authorized}, body: jsonEncode(body)))));

  /// Deletes what the API [path] names (redix-api #98), renewing an expired access token like [post].
  Future<http.Response> delete(String path) => _remember(_send(() => timed(http.delete(apiUri(path), headers: _authorized))));

  /// Sends the file [bytes], named [fileName], with the form [fields] beside it, to the API [path] as the signed-in user, renewing an expired access token like [post].
  Future<http.Response> postFile(String path, String fileName, List<int> bytes, {Map<String, String> fields = const {}}) => _remember(_send(() async {
    final request = http.MultipartRequest('POST', apiUri(path))
      ..headers.addAll(_authorized)
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final client = http.Client();
    try {
      return await timed(client.send(request).then(http.Response.fromStream), file: true);
    } finally {
      client.close();
    }
  }));

  /// Keeps [sent] until it is answered, whatever the answer, for [get] to wait on.
  Future<http.Response> _remember(Future<http.Response> sent) {
    _sending = Future.wait<void>([_sending, sent.then<void>((_) {}, onError: (Object _) {})]);
    return sent;
  }

  Map<String, String> get _authorized => {'Authorization': 'Bearer $_accessToken'};

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final response = await request();
    await clock.learn(response);
    if (response.statusCode != 401) {
      return response;
    }
    await _renewAfterRefusal();
    return isOpen ? request() : response;
  }

  /// Renews the session: one renewal after another, each with the token the last one left, because the API replaces the refresh token at every renewal and a second sent
  /// at once would end the session; once renewed it tells [renewals]. It runs when the app opens, when it comes back to the screen and [renewsBeforeExpiry] before the
  /// access token runs out (redix-api #126 R6).
  Future<void> renew() => _renewal = _renewal.then((_) async {
    if (await _renewOnce()) {
      _renewals.value++;
    }
  });

  /// Renews the session after a refused request, in turn like [renew], telling [renewals] nothing: what [renewals] reads again could be refused too, and renewing for
  /// that refusal would read again without end (redix-api #126 R6).
  Future<void> _renewAfterRefusal() => _renewal = _renewal.then((_) => _renewOnce());

  /// Sends the refresh token once; true once renewed. A refresh token the API refuses ends the session.
  Future<bool> _renewOnce() async {
    if (!isOpen) {
      return false;
    }
    try {
      final response = await timed(http.post(apiUri('/auth/refresh'), headers: jsonHeaders, body: jsonEncode({'refreshToken': _refreshToken})));
      if (response.statusCode == 200) {
        await _keep(response);
        return true;
      } else if (response.statusCode == 401) {
        await _end('signIn.sessionExpired');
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
    _renewBeforeExpiry(session['accessTokenExpiresAt'] as String? ?? '', answeredAt(response));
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

  /// When the API answered [response], by its own clock, as its Date header says, a kept copy's when it was read; the phone's clock for an answer that says none.
  static DateTime answeredAt(http.Response response) => HttpDate.parse(response.headers['date'] ?? HttpDate.format(DateTime.now()));

  Future<void> _end(String notice) async {
    _renewalTimer.cancel();
    _notice = notice;
    _apply({});
    await _storage.delete(key: _storageKey);
    await store.clear(_copies);
    await store.clear(_copyMoments);
    notifyListeners();
  }

  void _apply(Map<String, dynamic> session) {
    _accessToken = session['accessToken'] as String? ?? '';
    _refreshToken = session['refreshToken'] as String? ?? '';
    _userId = session['userId'] as String? ?? '';
    _username = session['username'] as String? ?? '';
    _displayName = session['displayName'] as String? ?? '';
    _email = session['email'] as String? ?? '';
    _mustChangePassword = session['mustChangePassword'] as bool? ?? false;
    _permissions = {...(session['permissions'] as List<dynamic>? ?? []).cast<String>()};
    _defaultProjectId = session['defaultProjectId'] as String? ?? '';
    _usesBiometrics = session['usesBiometrics'] as bool? ?? false;
    _access.value = (isOpen: isOpen, mustChangePassword: _mustChangePassword);
  }

  @override
  void dispose() {
    _renewalTimer.cancel();
    _renewals.dispose();
    _access.dispose();
    super.dispose();
  }
}

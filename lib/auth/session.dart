// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../offline/folder_store.dart';
import '../offline/connection.dart';
import '../offline/kept_copies.dart';
import '../offline/local_store.dart';
import 'server_clock.dart';
import '../words/words.dart';
import 'biometrics.dart';
import 'permission.dart';
import '../config/app_config.dart';
import '../format/number_format.dart';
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

  /// What the phone keeps of the API's answers for when the network is gone (FR-16).
  late final copies = KeptCopies(store);

  /// Whether the API answers, and the oldest copy shown since it stopped, for the line over every screen (redix-app #93 D2).
  final connection = Connection();

  /// The tries at the fingerprint or face before only a code works (AC-35.2).
  static const maxUnlockAttempts = 3;

  /// How long before its access token runs out the session renews on its own (redix-api #126 R6).
  static const renewsBeforeExpiry = Duration(seconds: 30);

  final FlutterSecureStorage _storage;
  final Biometrics _biometrics;
  static const _storageKey = 'session';

  /// Where the phone keeps, while Google's page is open, the verifier only it holds (redix-api #188 R8).
  static const _googleVerifierKey = 'googleVerifier';

  var _accessToken = '';

  /// The language the app shows, which every request asks the API to answer in: a built-in item named by its word in it (redix-api findings row 660).
  var _language = '';
  var _refreshToken = '';
  var _userId = '';
  var _displayName = '';
  var _email = '';
  var _mobile = '';
  var _numberOfRows = 0;
  var _renewal = Future<void>.value();
  var _sending = Future<void>.value();
  var _changesMade = 0;
  var _permissions = <String>{};
  var _defaultProjectId = '';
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

  /// The project sign-in opens directly, skipping the list (AC-37.1); empty when none, or when they can no longer read it (AC-37.2).
  String get defaultProjectId => _defaultProjectId;

  /// True when opening the app on this phone asks for a fingerprint or face (UC-011).
  bool get usesBiometrics => _usesBiometrics;

  /// True while the kept session waits for the fingerprint or face: 3 tries, then only a code works (AC-35.2).
  bool get canUnlock => _usesBiometrics && !isOpen && _unlockAttempts < maxUnlockAttempts;

  /// Makes [projectId] the default project, which sign-in opens directly. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> setDefaultProject(String projectId) => _changeThenRenew(() => post('/projects/$projectId/default', {}), 'projects');

  /// Clears the default project. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> removeDefaultProject() => _changeThenRenew(() => delete('/projects/default'), 'projects');

  /// Sends a change the session itself says, then renews the session so it says it: an empty string once made, otherwise the word key of the refusal,
  /// starting with [wordPrefix], or its noConnection when nothing answered.
  Future<String> _changeThenRenew(Future<http.Response> Function() send, String wordPrefix) async {
    try {
      final response = await send();
      if (response.statusCode >= 300) {
        return refusalOf(answerOf(response), wordPrefix);
      }
      await renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Not changed: $error');
      return connection.whyFailed('$wordPrefix.noConnection');
    }
  }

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
    await clock.open();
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
      return 'biometrics.notAvailable';
    }
    final changed = _renewal.then((_) => _changeBiometrics(on));
    _renewal = changed;
    return changed;
  }

  /// Sends [on] in its turn among the renewals and keeps the session the API answers before the next renewal takes its turn. An expired access token is
  /// renewed inside the same turn, since a renewal queued behind it would wait for it.
  Future<String> _changeBiometrics(bool on) async {
    try {
      final response = await _remember(_sendRenewingBy(() => timed(apiClient.post(apiUri('/auth/biometrics'), headers: _jsonIn(''), body: jsonEncode({'on': on}))), _renewOnce));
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

  /// Asks for a code to sign in with, sent to the email [login] is or to the email of the account whose mobile it is (redix-api #190 R1, R16), in [language],
  /// the phone's (AC-02.10); every ask sends one (the owner, 11 Dec 2026). Returns an empty string once asked, otherwise the word key of the refusal:
  /// `signIn.invalidLogin` or `signIn.noConnection`. What is neither is refused here first, as the API refuses it (redix-api #107 R2).
  Future<String> askForCode(String login, String language) async {
    if (!isLogin(login)) {
      return 'signIn.invalidLogin';
    }
    try {
      final body = jsonEncode({'login': loginAsSent(login)});
      final response = await _answerTo(() => timed(apiClient.post(apiUri('/auth/sign-in-code'), headers: {...jsonHeaders, 'Accept-Language': language}, body: body)));
      await config.holdCodeLifetime();
      return response.statusCode < 300 ? '' : refusalOf(answerOf(response), 'signIn');
    } on Exception catch (error) {
      debugPrint('Code not asked: $error');
      return connection.whyFailed('signIn.noConnection');
    }
  }

  /// Signs in with the code the last [askForCode] for [login] sent (FR-01), as [typedCode] was typed, in [language], the one the person's notices are emailed in
  /// (redix-api #124 R13). Returns an empty string once the session is open, otherwise the word key of the refusal: `signIn.codeWrong` or `signIn.noConnection`. A
  /// code that cannot be right is refused here first, spending none of the API's tries (redix-api #107 R2).
  Future<String> signIn(String login, String install, String typedCode, String language) async {
    final code = codeAsSent(typedCode);
    if (refusalOfCode(code).isNotEmpty) {
      return refusalOfCode(code);
    }
    try {
      final body = jsonEncode({'login': loginAsSent(login), 'install': install, 'code': code});
      final response = await _answerTo(() => timed(apiClient.post(apiUri('/auth/sign-in-code/finish'), headers: {...jsonHeaders, 'Accept-Language': language}, body: body)));
      return await _opened(response);
    } on Exception catch (error) {
      debugPrint('Sign-in failed: $error');
      return connection.whyFailed('signIn.noConnection');
    }
  }

  /// Opens the session [response] answers a sign-in with, or says why it was refused. A different person signing in on this phone first forgets the
  /// copies the one before kept, which a locked session of theirs left behind (redix-api #232 R5).
  Future<String> _opened(http.Response response) async {
    if (response.statusCode != 200) {
      return refusalOf(answerOf(response), 'signIn');
    }
    _notice = '';
    if (answerOf(response).text('userId') != (await _kept()).text('userId')) {
      await copies.clear();
    }
    await _keep(response);
    return '';
  }

  /// Opens REDIX's Telegram bot in Telegram, for the first-time steps: start, then share the number (redix-api #215 R1, D13).
  Future<void> openTelegram() async {
    await launchUrl(apiUri('/auth/telegram'), mode: LaunchMode.externalApplication);
  }

  /// Opens Google's page in the phone's browser, in [language], to sign in with a Google account, the second way in (redix-api #188 R1, R3, #190 R20): the phone keeps a
  /// verifier only it holds and sends its challenge, so the code REDIX's page hands back opens nothing in another app's hands (R8).
  Future<void> beginGoogleSignIn(String language) async {
    final random = Random.secure();
    final verifier = base64Url.encode([for (var i = 0; i < 32; i++) random.nextInt(256)]).replaceAll('=', '');
    await _storage.write(key: _googleVerifierKey, value: verifier);
    final challenge = base64Url.encode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', '');
    final start = apiUri('/auth/google/start').replace(queryParameters: {'app': appLinkScheme, 'challenge': challenge, 'language': language});
    await launchUrl(start, mode: LaunchMode.externalApplication);
  }

  /// Finishes signing in with Google from [link], the app's own link REDIX's page after Google sent the phone to: the code it brought, traded on this phone's [install]
  /// with the verifier [beginGoogleSignIn] kept, which is spent either way (R8), in [language], the one the person's notices are emailed in (redix-api #124 R13). A
  /// refusal becomes the sign-in screen's notice: `signIn.googleFailed` or `signIn.noConnection`.
  Future<void> finishGoogleSignIn(Uri link, String install, String language) async {
    final verifier = await _storage.read(key: _googleVerifierKey) ?? '';
    await _storage.delete(key: _googleVerifierKey);
    final refusal = await _tradeGoogleCode(link.queryParameters['code'] ?? '', verifier, install, language);
    if (refusal.isNotEmpty) {
      _notice = refusal;
      notifyListeners();
    }
  }

  Future<String> _tradeGoogleCode(String code, String verifier, String install, String language) async {
    if (verifier.isEmpty || code.isEmpty) {
      return 'signIn.googleFailed';
    }
    try {
      final body = jsonEncode({'code': code, 'verifier': verifier, 'install': install});
      return await _opened(await _answerTo(() => timed(apiClient.post(apiUri('/auth/google/finish'), headers: {...jsonHeaders, 'Accept-Language': language}, body: body))));
    } on Exception catch (error) {
      debugPrint('Google sign-in not finished: $error');
      return connection.whyFailed('signIn.noConnection');
    }
  }

  /// Signs out of this phone (UC-062). The phone forgets its tokens first and tells the server after, with the token it held, so leaving never waits on the network
  /// (findings row 700); the server closes the session when told, or after 12 hours unused when it cannot be reached.
  Future<void> signOut() async {
    final told = _answerTo(() => timed(apiClient.post(apiUri('/auth/sign-out'), headers: _jsonIn(''), body: jsonEncode({}))));
    unawaited(told.then<void>((_) {}, onError: (Object error) => debugPrint('Sign-out not sent: $error')));
    await _end('');
  }

  /// Who is signed in; empty when nobody is.
  String get userId => _userId;

  /// Their name as it shows on entries, their email until they type one (redix-api #190 D12); empty when nobody is.
  String get displayName => _displayName;

  /// Their email, which Settings shows under «بريدي» (redix-api #127, AC-56.1); empty when nobody is.
  String get email => _email;

  /// Their mobile, which signs in too (redix-api #190 R16); empty when none.
  String get mobile => _mobile;

  /// How many rows each of their lists reads at a time, in the app and on the web, which Settings shows and changes (the owner, 30 Dec 2026, redix-api #235 R9); zero
  /// when nobody is signed in, when no page counts as full.
  int get numberOfRows => _numberOfRows;

  /// Keeps the user's own number of rows (redix-api #235 R9 to R11), 50 for any larger as the API keeps it, then renews the session, which says it. Returns an empty
  /// string once kept, otherwise the word key of the refusal: `users.invalidNumberOfRows` for what is no whole number above zero, refused here first as the API refuses
  /// it (redix-api #107 R2), or `users.noConnection`.
  Future<String> keepNumberOfRows(String typed) async {
    final number = int.tryParse(westernDigits(typed.trim())) ?? 0;
    if (number <= 0) {
      return 'users.invalidNumberOfRows';
    }
    return _changeThenRenew(() => put('/me/number-of-rows', {'numberOfRows': number}), 'users');
  }

  /// Asks for a code to [email], the new address typed in Settings › «بريدي» (redix-api #127, AC-56.1), in [language], the phone's (AC-02.10); the email stays as it was until the
  /// code is entered. Returns an empty string once sent, otherwise the word key of the refusal: `users.emailInvalid`, `users.emailTaken` or
  /// `users.noConnection`.
  /// An email that cannot be an address is refused here first (redix-api #107 R2).
  Future<String> askEmailCode(String email, String language) async {
    if (refusalOfEmail(email).isNotEmpty) {
      return 'users.${refusalOfEmail(email)}';
    }
    try {
      final response = await post('/me/email', {'email': email}, language: language);
      return response.statusCode < 300 ? '' : refusalOf(answerOf(response), 'users');
    } on Exception catch (error) {
      debugPrint('Email code not asked: $error');
      return connection.whyFailed('users.noConnection');
    }
  }

  /// Makes [email], the address the last code went to, the user's once [typedCode] is right (redix-api #127, AC-56.1), then renews the session, which says it. Returns an
  /// empty string once made, otherwise the word key of the refusal: `signIn.codeWrong`, `users.emailTaken` or `users.noConnection`, the word the first step says too.
  /// A code that cannot be right is refused here first, spending none of the API's tries; one typed in Arabic digits is sent in Western digits (redix-api #107 R2).
  Future<String> confirmEmail(String email, String typedCode) async {
    final code = codeAsSent(typedCode);
    if (refusalOfCode(code).isNotEmpty) {
      return refusalOfCode(code);
    }
    try {
      final response = await post('/me/email/confirm', {'email': email, 'code': code});
      if (response.statusCode >= 300) {
        return refusalOf(answerOf(response), response.statusCode == 409 ? 'users' : 'signIn');
      }
      await renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Email not confirmed: $error');
      return connection.whyFailed('users.noConnection');
    }
  }

  /// Keeps the user's own name and mobile, which Settings shows under «اسمي وجوالي» (redix-api #190 R2, D12), then renews the session, which says them; a name left empty
  /// becomes their email. Returns an empty string once kept, otherwise the word key of the refusal: `users.invalidName`, `users.invalidMobile`, `users.mobileTaken` or
  /// `users.noConnection`. What the API would refuse of its own is refused here first (redix-api #107 R2).
  Future<String> keepDetails(String displayName, String mobile) async {
    final wrong = refusalOfDetails(displayName, mobile);
    if (wrong.isNotEmpty) {
      return 'users.$wrong';
    }
    return _changeThenRenew(() => put('/me', {'displayName': displayName, 'mobile': westernDigits(mobile)}), 'users');
  }

  /// Reads the API [path] as the signed-in user, renewing an expired access token like [post]. A list read is kept unless it searches
  /// ([KeptCopies.keepsCopyOf]), and without a network the kept copy answers (FR-16),
  /// dated when it was read, so what shows it can say how old it is.
  Future<http.Response> get(String path) async {
    final http.Response response;
    try {
      response = await read(path);
    } on Exception {
      final copy = await copies.copyOf(path);
      if (copy.isEmpty) {
        rethrow;
      }
      final moment = await copies.momentOf(path);
      if (moment.isNotEmpty) {
        connection.showedCopy(HttpDate.parse(moment));
      }
      return http.Response.bytes(utf8.encode(copy), 200, headers: {if (moment.isNotEmpty) 'date': moment});
    }
    if (response.statusCode == 200 && (response.headers['content-type'] ?? 'application/json').contains('json') && KeptCopies.keepsCopyOf(path)) {
      unawaited(copies.keepCopy(path, utf8.decode(response.bodyBytes)));
    }
    return response;
  }

  /// Reads the API [path] and keeps nothing, waiting for a [file] as long as a file may take (UC-070). It waits for what was sent before it, a file aside, so its answer already
  /// holds those changes.
  Future<http.Response> read(String path, {bool file = false}) async {
    await _sending;
    return _send(() => timed(apiClient.get(apiUri(path), headers: _authorized), file: file));
  }

  /// Sends [body] as JSON to the API [path] as the signed-in user, asking for its words in [language] when one is named (redix-api #127). An expired access token is renewed
  /// once and the request sent again; a session the API refuses to renew ends.
  Future<http.Response> post(String path, Map<String, Object> body, {String language = ''}) =>
      _remember(_send(() => timed(apiClient.post(apiUri(path), headers: _jsonIn(language), body: jsonEncode(body)))));

  /// Sends [body] as JSON to the API [path] as a plain edit of what the path names (redix-api #98), in [language] and renewing an expired access token like [post].
  Future<http.Response> put(String path, Map<String, Object> body, {String language = ''}) =>
      _remember(_send(() => timed(apiClient.put(apiUri(path), headers: _jsonIn(language), body: jsonEncode(body)))));

  Map<String, String> _jsonIn(String language) => {...jsonHeaders, ..._authorized, if (language.isNotEmpty) 'Accept-Language': language};

  /// Deletes what the API [path] names (redix-api #98), renewing an expired access token like [post].
  Future<http.Response> delete(String path) => _remember(_send(() => timed(apiClient.delete(apiUri(path), headers: _authorized))));

  /// Sends the file [bytes], named [fileName], with the form [fields] beside it, to the API [path] as the signed-in user, renewing an expired access token like [post].
  Future<http.Response> postFile(String path, String fileName, List<int> bytes, {Map<String, String> fields = const {}}) => _counted(_send(() async {
    final request = http.MultipartRequest('POST', apiUri(path))
      ..headers.addAll(_authorized)
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    return timed(apiClient.send(request).then(http.Response.fromStream), file: true);
  }));

  /// Keeps [sent] until it is answered, whatever the answer, for [get] to wait on, and counts it as [_counted] does.
  Future<http.Response> _remember(Future<http.Response> sent) {
    _sending = Future.wait<void>([_sending, _counted(sent).then<void>((_) {}, onError: (Object _) {})]);
    return sent;
  }

  /// Counts [sent] once the API accepted it (redix-app #122 R8). A file is only counted: no read waits for it, since a large one may take minutes in the background (findings
  /// row 692).
  Future<http.Response> _counted(Future<http.Response> sent) => sent.then((response) {
    if (response.statusCode < 300) {
      _changesMade++;
    }
    return response;
  });

  /// Whether the API accepted a change while [away] ran: a screen coming back reads again only then (redix-app #122 R8, D2). A change still being sent as it comes back
  /// is waited for, so the read after it never shows what was there before.
  Future<bool> changedWhile(Future<Object?> away) async {
    final before = _changesMade;
    await away;
    await _sending;
    return _changesMade != before;
  }

  /// Asks the API to answer in [language], the app's, from now on.
  void speak(String language) => _language = language;

  Map<String, String> get _authorized => {'Authorization': 'Bearer $_accessToken', if (_language.isNotEmpty) 'Accept-Language': _language};

  Future<http.Response> _send(Future<http.Response> Function() request) => _sendRenewingBy(request, _renewAfterRefusal);

  /// What the API answers [request], sent once more after [renewing] when its access token had expired.
  Future<http.Response> _sendRenewingBy(Future<http.Response> Function() request, Future<Object?> Function() renewing) async {
    final response = await _answerTo(request);
    await clock.learn(response);
    if (response.statusCode != 401) {
      return response;
    }
    await renewing();
    return isOpen ? _answerTo(request) : response;
  }

  /// What the API answers [request], telling [connection] whether it answered at all: any answer, a refusal or a server error too, or none (redix-app #93 D2, R10).
  Future<http.Response> _answerTo(Future<http.Response> Function() request) async {
    try {
      final response = await request();
      connection.answered();
      return response;
    } on Exception {
      connection.cut();
      rethrow;
    }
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
      final response = await timed(apiClient.post(apiUri('/auth/refresh'), headers: jsonHeaders, body: jsonEncode({'refreshToken': _refreshToken})));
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
    _renewBeforeExpiry(session.text('accessTokenExpiresAt'), answeredAt(response));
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
    await copies.clear();
    connection.answered();
    notifyListeners();
  }

  void _apply(Map<String, dynamic> session) {
    _accessToken = session.text('accessToken');
    _refreshToken = session.text('refreshToken');
    _userId = session.text('userId');
    _displayName = session.text('displayName');
    _email = session.text('email');
    _mobile = session.text('mobile');
    _numberOfRows = session.count('numberOfRows');
    _permissions = {...(session.list('permissions')).cast<String>()};
    _defaultProjectId = session.text('defaultProjectId');
    _usesBiometrics = session.flag('usesBiometrics');
    _access.value = isOpen;
  }

  @override
  void dispose() {
    _renewalTimer.cancel();
    _renewals.dispose();
    _access.dispose();
    connection.dispose();
    super.dispose();
  }
}

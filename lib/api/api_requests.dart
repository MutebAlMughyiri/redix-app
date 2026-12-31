// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api.dart';
import '../auth/server_clock.dart';
import '../config/app_config.dart';
import '../offline/connection.dart';
import '../offline/kept_copies.dart';
import '../offline/local_store.dart';

/// The one way the app calls the API (UC-002, UC-070): what it reads and sends as the signed-in person, sent once more after a refused access token
/// is renewed, and what it sends before there is a session. Every answer teaches [clock] the server's time (redix-app #107 D2) and tells
/// [connection] whether the API answered (redix-app #93 D2); a list read is kept in [copies] for when the network is gone (FR-16). The session
/// it sends as hands it its access token and its renewal, which stay the session's own.
class ApiRequests {
  /// The requests sent with the access token [_accessToken] holds now, renewed by [_renewAfterRefusal] after a refused one, told the token refused, keeping what they read
  /// in [store].
  ApiRequests(this.store, this._accessToken, this._renewAfterRefusal);

  /// What this phone keeps of what it read, and of what waits to be sent.
  final LocalStore store;

  /// The server's clock as the phone knows it, learned from every answer (redix-app #107, D2).
  late final clock = ServerClock(store);

  /// What the phone keeps of the API's answers for when the network is gone (FR-16).
  late final copies = KeptCopies(store);

  /// Whether the API answers, and the oldest copy shown since it stopped, for the line over every screen (redix-app #93 D2).
  final connection = Connection();

  final String Function() _accessToken;
  final Future<Object?> Function(String refused) _renewAfterRefusal;

  /// The language the app shows, which every request asks the API to answer in: a built-in item named by its word in it (redix-api findings row 660).
  var _language = '';
  var _sending = Future<void>.value();
  var _changesMade = 0;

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
  Future<http.Response> post(String path, Map<String, Object> body, {String language = ''}) => postRenewingBy(path, body, _renewAfterRefusal, language);

  /// Sends [body] as [post] does, but renewed by [renewing] after a refused access token: a change that takes its turn among the session's renewals renews inside that
  /// turn, since a renewal queued behind it would wait for it (redix-api #232 R4).
  Future<http.Response> postRenewingBy(String path, Map<String, Object> body, Future<Object?> Function(String refused) renewing, [String language = '']) =>
      _remember(_sendRenewingBy(() => timed(apiClient.post(apiUri(path), headers: _jsonIn(language), body: jsonEncode(body))), renewing));

  /// Sends an empty body to the API [path] as the signed-in user once, neither renewed, waited for nor counted: what signing out tells the API with the token the
  /// phone held (findings row 700).
  Future<http.Response> postOnce(String path) => _answerTo(() => timed(apiClient.post(apiUri(path), headers: _jsonIn(''), body: jsonEncode({}))));

  /// Sends [body] as JSON to the API [path] as nobody yet, before there is a session, asking for its words in [language]: what a sign-in sends.
  Future<http.Response> postSignedOut(String path, Map<String, Object> body, String language) =>
      _answerTo(() => timed(apiClient.post(apiUri(path), headers: {...jsonHeaders, 'Accept-Language': language}, body: jsonEncode(body))));

  /// Sends [body] as JSON to the API [path] as a plain edit of what the path names (redix-api #98), in [language] and renewing an expired access token like [post].
  Future<http.Response> put(String path, Map<String, Object> body, {String language = ''}) => _remember(putUncounted(path, body, language));

  /// Sends [body] to [path] as [put] does, but neither waited for by [get] nor counted by [changedWhile]: a change no screen reads again for, as a list's number of
  /// rows (redix-app #122 R10).
  Future<http.Response> putUncounted(String path, Map<String, Object> body, [String language = '']) =>
      _send(() => timed(apiClient.put(apiUri(path), headers: _jsonIn(language), body: jsonEncode(body))));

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

  /// Sends what [send] sends and answers what [answered] makes of the API's answer: an empty string once taken, otherwise the word key of the refusal. When nothing
  /// answered, the word key of why, under [prefix]: `prefix.noConnection`, or that the answer could not be read ([Connection.whyFailed]); [what] names it in the log.
  Future<String> sent(String what, String prefix, Future<http.Response> Function() send, Future<String> Function(http.Response response) answered) async {
    try {
      return await answered(await send());
    } on Exception catch (error) {
      debugPrint('$what: $error');
      return connection.whyFailed('$prefix.noConnection');
    }
  }

  /// Asks the API to answer in [language], the app's, from now on.
  void speak(String language) => _language = language;

  Map<String, String> get _authorized => {'Authorization': 'Bearer ${_accessToken()}', if (_language.isNotEmpty) 'Accept-Language': _language};

  Future<http.Response> _send(Future<http.Response> Function() request) => _sendRenewingBy(request, _renewAfterRefusal);

  /// What the API answers [request], sent once more after [renewing] when its access token had expired, told the token the API refused, while a session stays open to
  /// send it with. [request] reads the access token as it starts, so the one read just before it is the one sent.
  Future<http.Response> _sendRenewingBy(Future<http.Response> Function() request, Future<Object?> Function(String refused) renewing) async {
    final sentWith = _accessToken();
    final response = await _answerTo(request);
    await clock.learn(response);
    if (response.statusCode != 401) {
      return response;
    }
    await renewing(sentWith);
    return _accessToken().isNotEmpty ? _answerTo(request) : response;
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

  /// Lets go of [connection], once the session that sends these requests is gone.
  void dispose() => connection.dispose();
}

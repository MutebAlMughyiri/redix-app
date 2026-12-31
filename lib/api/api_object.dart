// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:http/http.dart' as http;

import 'api.dart';
import '../auth/session.dart';
import '../auth/server_clock.dart';

/// What the API answered a change: the word key of its refusal, empty once made, and the JSON object it answered, empty for none or when the API could not be
/// reached: for a change whose answer says more than a code (redix-api #230).
typedef ChangeAnswer = ({String refusal, Map<String, dynamic> body});

/// Something the API owns, as it last answered, and the way to change it. What it reads is kept on the phone by [ApiRequests.get], which answers with that copy while there
/// is no network (FR-16), until sign-out.
abstract class ApiObject<T> extends ChangeNotifier {
  /// What the API at [_path] answers, made from JSON by [_fromJson], whose word keys start with [_wordPrefix]; [_empty] until it answers.
  ApiObject(this._session, this._path, this._wordPrefix, this._fromJson, this._empty) : _value = _empty, _numberOfRowsReadAt = _session.mine.numberOfRows {
    _session.addListener(_forgetAtSignOut);
  }

  final Session _session;
  String _path;

  /// The server's clock, as the session this reads through knows it (redix-app #107).
  ServerClock get clock => _session.requests.clock;
  final String _wordPrefix;
  final T Function(Object? json) _fromJson;
  final T _empty;

  T _value;
  var _answeredAt = DateTime.fromMillisecondsSinceEpoch(0);
  var _message = '';
  var _isLoading = false;
  var _isNotFound = false;
  int _numberOfRowsReadAt;

  /// What the API last answered.
  T get value => _value;

  /// When it was last answered, by the API's clock: the moment a copy kept on the phone was read when it answered without a network (FR-16).
  DateTime get answeredAt => _answeredAt;

  /// The word key saying it could not be read: its own, asking to check the network, when the API could not be reached, otherwise that its answer could not be
  /// read (Connection.whyFailed).
  @protected
  String get loadFailedKey => _session.requests.connection.whyFailed('$_wordPrefix.loadFailed');

  /// The word key of why it could not be read; empty when it could.
  String get message => _message;

  /// True while it is being read.
  bool get isLoading => _isLoading;

  /// True when the last read was answered that what it names is not there (404): gone, or not the user's to see. Never a failure to reach the API, which [message] says
  /// alone; a 404 says [message] too, so a screen that does not ask tells it as before (redix-api findings row 401).
  bool get isNotFound => _isNotFound;

  /// True when the last read could not be made because the API could not be reached at all, not because it refused: what a search on the API says it needs the network
  /// for, keeping what it showed (redix-app #93 R9).
  bool get cannotReachApi => _message.isNotEmpty && _session.requests.connection.isCut;

  /// True while its first read runs, nothing answered yet, so what shows it waits rather than draws the empty value as an answer (findings row
  /// 397).
  bool get waitsForItsFirstAnswer => _isLoading && _neverAnswered;

  /// True until the API first answers it after sign-in.
  bool get _neverAnswered => _answeredAt.millisecondsSinceEpoch == 0;

  /// True for what is read only while something shows it, so no path reads it hidden (redix-app #122 R7, D1).
  @protected
  bool get readsOnlyWhileShown => false;

  /// Points at the API [path], for something whose address follows what is asked. What is still on its way from the old address never shows.
  @protected
  void pointAt(String path) => _path = path;

  /// Shows [value], found some other way than by reading the API.
  @protected
  void show(T value) {
    _value = value;
    _message = '';
    notifyListeners();
  }

  /// What one user read never shows to the next on this phone, even for the moment the next one takes to load (BR-33), nor when it was read, so the next one reads it
  /// again (redix-app #122 G6).
  void _forgetAtSignOut() {
    if (!_session.isOpen) {
      _value = _empty;
      _answeredAt = DateTime.fromMillisecondsSinceEpoch(0);
    }
  }

  /// Has it read again after each renewal of the session, so what the server changed for the user shows so soon, a project they were made inactive in
  /// (redix-api #126 R6) or a join request approved (redix-api #202): the one owner of reading again after a renewal, for what a renewal can change. It takes the
  /// place of [readAgainOnNumberOfRows], so a renewal reads it once.
  @protected
  void readAgainOnRenewal() => _session.renewals
    ..removeListener(_followNumberOfRows)
    ..addListener(load);

  /// Has a list read a page at a time read again once the person's number of rows is another than it was read at, kept in Settings, on the web or on another phone, so
  /// its pages are all of one size and it scrolls on to its end (redix-app #122 R10, D4, redix-api #235 R9, findings row 735).
  @protected
  void readAgainOnNumberOfRows() => _session.renewals.addListener(_followNumberOfRows);

  /// Reads it again after a renewal, the only way the number of rows changes, only while a screen shows it, since a screen that opens reads it anyway.
  void _followNumberOfRows() {
    if (hasListeners && _session.mine.numberOfRows != _numberOfRowsReadAt) {
      unawaited(load());
    }
  }

  @override
  void dispose() {
    _session.removeListener(_forgetAtSignOut);
    _session.renewals
      ..removeListener(_followNumberOfRows)
      ..removeListener(load);
    super.dispose();
  }

  /// Reads it for a screen that is opening. The read waits for the frame in progress, because another screen sharing this may still be building.
  void loadOnOpen() {
    _isLoading = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => load());
  }

  /// Reads it for a screen that is opening, unless it answered since sign-in or is being read: a list the screen before has just read (redix-app #122 R9, D3).
  void loadOnOpenOnce() {
    if (!_isLoading && _neverAnswered) {
      loadOnOpen();
    }
  }

  /// Reads it from the API, through [readAt]; nothing while it [readsOnlyWhileShown] and nothing shows it.
  Future<void> load() async {
    if (readsOnlyWhileShown && !hasListeners) {
      return;
    }
    final path = _path;
    _numberOfRowsReadAt = _session.mine.numberOfRows;
    _isLoading = true;
    _message = '';
    notifyListeners();
    var value = _value;
    var message = '';
    var isNotFound = false;
    try {
      value = await readAt(path);
    } on Exception catch (error) {
      debugPrint('$path not read: $error');
      message = loadFailedKey;
      isNotFound = error is NotFound;
    }
    if (path == _path) {
      _value = value;
      _message = message;
      _isNotFound = isNotFound;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// What the API at [path] answers now, made as this is, without showing it: the one way it and the next page of a list read a page at a time (redix-app #89) are read.
  /// One that cannot be read throws an [Exception], a copy kept in a shape this version no longer reads included ([madeFrom], redix-api #126).
  @protected
  Future<T> readAt(String path) async {
    final response = await _session.requests.get(path);
    if (response.statusCode == 404) {
      throw NotFound(path);
    }
    if (response.statusCode == 409) {
      throw ListChanged(path);
    }
    if (response.statusCode != 200) {
      throw http.ClientException('$path answered ${response.statusCode}');
    }
    _answeredAt = answeredAtOf(response);
    return madeFrom(response, _fromJson);
  }

  /// Sends a change to the API [path] and, once it has answered, reads this again, so what someone else changed shows as it is now.
  /// Returns an empty string once changed, otherwise the word key of the refusal, under [wordPrefix] when that is not empty, for a change other screens also make.
  @protected
  Future<String> change(String path, Map<String, Object> body, {String wordPrefix = ''}) async => (await _send(path, () => _session.requests.post(path, body), wordPrefix)).refusal;

  /// Sends a change as [change] does, and answers with what the API answered beside its refusal.
  @protected
  Future<ChangeAnswer> changeAnswered(String path, Map<String, Object> body) => _send(path, () => _session.requests.post(path, body), '');

  /// Sends a plain edit of what the API [path] names (redix-api #98), and answers as [change] does, its refusal under [wordPrefix] when that is not empty.
  @protected
  Future<String> put(String path, Map<String, Object> body, {String wordPrefix = ''}) async => (await _send(path, () => _session.requests.put(path, body), wordPrefix)).refusal;

  /// Deletes what the API [path] names (redix-api #98), and answers as [change] does.
  @protected
  Future<String> deleteAt(String path, {String wordPrefix = ''}) async => (await _send(path, () => _session.requests.delete(path), wordPrefix)).refusal;

  /// Sends the file [bytes], named [name], with the form [fields] beside it, to the API [path], and answers as [change] does, its refusal under [wordPrefix] when that is not empty.
  @protected
  Future<String> sendFile(String path, String name, List<int> bytes, {Map<String, String> fields = const {}, String wordPrefix = ''}) async => (await sendFileAnswered(path, name, bytes, fields: fields, wordPrefix: wordPrefix)).refusal;

  /// Sends a file as [sendFile] does, and answers with what the API answered beside its refusal.
  @protected
  Future<ChangeAnswer> sendFileAnswered(String path, String name, List<int> bytes, {Map<String, String> fields = const {}, String wordPrefix = ''}) => _send(path, () => _session.requests.postFile(path, name, bytes, fields: fields), wordPrefix);

  Future<ChangeAnswer> _send(String path, Future<http.Response> Function() send, String wordPrefix) async {
    final prefix = wordPrefix.isEmpty ? _wordPrefix : wordPrefix;
    try {
      final response = await send();
      await load();
      final body = answerOf(response);
      return (refusal: response.statusCode < 300 ? '' : refusalOf(body, prefix), body: body);
    } on Exception catch (error) {
      debugPrint('$path not changed: $error');
      return (refusal: _session.requests.connection.whyFailed('$prefix.noConnection'), body: const <String, dynamic>{});
    }
  }
}

/// A page the API answered that the list it was asked after changed under it (409 listChanged): the row its `before` names is gone, so the list is read again from its
/// first page (redix-api #235 D6).
class ListChanged implements Exception {
  /// The read of [path].
  const ListChanged(this.path);

  /// What was read.
  final String path;

  @override
  String toString() => '$path answered 409';
}

/// A read the API answered that what [path] names is not there (404), as opposed to one that could not reach it (redix-api findings row 401).
class NotFound implements Exception {
  /// The read of [path].
  const NotFound(this.path);

  /// What was read.
  final String path;

  @override
  String toString() => '$path answered 404';
}

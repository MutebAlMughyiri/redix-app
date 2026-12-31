// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api/api.dart';
import '../attachments/picked_file.dart';
import '../auth/session.dart';
import 'local_store.dart';
import 'pending_entry.dart';

/// The entries waiting on this phone for the network (UC-029, FR-16). It tries them while the app runs, so they are sent within a minute of the network returning (AC-16.1). Each carries
/// the id made on the phone, so an upload that was cut and sent again lands once (AC-16.3). They survive a sign-out, and go only with the person who entered them.
class Outbox extends ChangeNotifier {
  /// The entries sent through [_session], kept in [_store].
  Outbox(this._session, this._store) {
    _tries = Timer.periodic(tryEvery, (_) => send());
  }

  /// How often the entries are tried: AC-16.1 allows a minute for all of them.
  static const tryEvery = Duration(seconds: 20);

  static const _folder = 'outbox';
  static const _files = 'outbox-files';

  final Session _session;
  final LocalStore _store;
  final _all = <PendingEntry>[];
  var _isSending = false;
  late final Timer _tries;

  /// The signed-in person's entries in the project [projectId].
  List<PendingEntry> of(String projectId) => _all.where((entry) => entry.ownerId == _session.userId && entry.projectId == projectId).toList();

  /// Reads what an earlier run kept, and tries it.
  Future<void> start() async {
    for (final name in await _store.namesIn(_folder)) {
      _all.add(PendingEntry.fromJson(jsonDecode(await _store.read(_folder, name)) as Map<String, dynamic>));
    }
    notifyListeners();
    await send();
  }

  @override
  void dispose() {
    _tries.cancel();
    super.dispose();
  }

  /// Sends [body] to the entry [route] of the project [projectId] now: `entries` records a new entry, `entries/{id}` changes that one, so it is put (redix-api #98).
  Future<http.Response> deliver(String projectId, String route, Map<String, Object> body) {
    final path = '/projects/$projectId/$route';
    return route == 'entries' ? _session.requests.post(path, body) : _session.requests.put(path, body);
  }

  /// Keeps an entry of the project [projectId] for the API [route], with [file] if it has one still to send. A second edit of the same entry takes the first's place,
  /// so it is the one sent and the first's sending never deletes it (findings row 687).
  Future<void> keep({required String projectId, required String route, required Map<String, Object> body, required PickedFile file, String title = '', String details = ''}) async {
    final entry = PendingEntry(ownerId: _session.userId, projectId: projectId, route: route, body: body, fileName: file.name, title: title, details: details);
    if (!file.isNone) {
      await _store.writeBytes(_files, entry.id, file.bytes);
    }
    _all
      ..removeWhere((waiting) => waiting.id == entry.id)
      ..add(entry);
    await _save(entry);
    notifyListeners();
  }

  /// Sends a refused [entry] again.
  Future<void> sendAgain(PendingEntry entry) async {
    entry.refusal = '';
    await _save(entry);
    notifyListeners();
    await send();
  }

  /// Forgets [entry] and its file, unless an edit since took its place (findings row 687).
  Future<void> discard(PendingEntry entry) async {
    if (!_all.remove(entry)) {
      return;
    }
    await _store.delete(_folder, entry.id);
    await _store.delete(_files, entry.id);
    notifyListeners();
  }

  /// Tries what waits, one at a time, until the network fails; an entry discarded, or replaced by a later edit, while another was sending is not sent (findings row 687).
  Future<void> send() async {
    if (_isSending || !_session.isOpen) {
      return;
    }
    _isSending = true;
    try {
      for (final entry in _all.where((entry) => entry.ownerId == _session.userId && !entry.isRefused).toList()) {
        if (!_session.isOpen) {
          break;
        }
        if (_all.contains(entry)) {
          await _sendOne(entry);
        }
      }
    } on Exception catch (error) {
      debugPrint('Entries not sent yet: $error');
    } finally {
      _isSending = false;
    }
  }

  /// Sends [entry], its file first; an entry forgotten, or replaced by a later edit, while its file was uploading is not sent (findings row 687, redix-api #232 R2).
  Future<void> _sendOne(PendingEntry entry) async {
    if (entry.fileName.isNotEmpty) {
      final bytes = await _store.readBytes(_files, entry.id);
      final kept = await _session.requests.postFile('/projects/${entry.projectId}/attachments', entry.fileName, bytes);
      if (_undecided(kept.statusCode)) {
        return;
      }
      final answer = answerOf(kept);
      if (kept.statusCode >= 300) {
        return _refuse(entry, refusalOf(answer, 'attachments'));
      }
      entry
        ..body['attachmentId'] = answer['id'] as String
        ..fileName = '';
      await _save(entry);
      if (!_all.contains(entry)) {
        return;
      }
    }
    final sent = await deliver(entry.projectId, entry.route, entry.body);
    if (_undecided(sent.statusCode)) {
      return;
    }
    if (sent.statusCode >= 300) {
      return _refuse(entry, refusalOf(answerOf(sent), 'expenses'));
    }
    await discard(entry);
  }

  /// Whether an answer with [status] decided nothing about the entry - the server failed, the session ended, or the API asks to wait - so it
  /// stays waiting rather than refused (findings row 395).
  static bool _undecided(int status) => status >= 500 || status == 401 || status == 408 || status == 429;

  Future<void> _refuse(PendingEntry entry, String refusal) async {
    entry.refusal = refusal;
    await _save(entry);
    notifyListeners();
  }

  /// Writes [entry] down while it still waits, so an edit sending when a later one took its place never writes over it (findings row 687).
  Future<void> _save(PendingEntry entry) async {
    if (_all.contains(entry)) {
      await _store.write(_folder, entry.id, jsonEncode(entry));
    }
  }
}

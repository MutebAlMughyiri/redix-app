// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import '../api/api.dart';
import '../attachments/picked_file.dart';
import 'saved_entry.dart';
import '../auth/session.dart';
import '../offline/connection.dart';
import '../offline/outbox.dart';

/// What recording an entry came to (redix-api #110): why it was refused and over which column, whether it waits on the phone, and whether a contractor payment went
/// beyond its contract's value.
class Recorded {
  /// Recorded, or refused over [refusal] and the column [refusedColumnKey]; [wasKept] while it waits on the phone, [wasOverrun] for a payment beyond its contract.
  const Recorded({this.refusal = '', this.refusedColumnKey = '', this.wasKept = false, this.wasOverrun = false});

  /// The word key of why it was refused; empty once recorded or kept.
  final String refusal;

  /// The key of the column it was refused over; empty when none.
  final String refusedColumnKey;

  /// Whether it waits on the phone for the network, rather than being sent.
  final bool wasKept;

  /// Whether the contractor payment took its contract beyond its value.
  final bool wasOverrun;
}

/// Records a project's entries on the API, whatever their table (redix-api #110): a purchase, a contractor payment or revenue, all through one route, or
/// kept in the outbox while there is no network. It sends what was typed; the API computes every figure.
class EntryRecording {
  /// The entries of the project [projectId], recorded through [_session] and kept in [_outbox] while offline.
  EntryRecording(this._session, this.projectId, this._outbox);

  final Session _session;
  final Outbox _outbox;

  /// The project these entries belong to.
  final String projectId;

  /// What the entry [id] holds, to change it; empty when it cannot be read, an answer that is not one entry (findings row 184) or a copy kept in a shape this version
  /// no longer reads ([madeFrom], redix-api #126) included.
  Future<SavedEntry> read(String id) async {
    try {
      final response = await _session.requests.get('/projects/$projectId/entries/$id');
      if (response.statusCode != 200) {
        return SavedEntry.none();
      }
      return madeFrom<SavedEntry>(response, (json) => SavedEntry.fromJson(json! as Map<String, dynamic>));
    } on Exception catch (error) {
      debugPrint('Entry not read: $error');
      return SavedEntry.none();
    }
  }

  /// Keeps [body] and its [file] on the phone, when the file could not reach the API, its row saying [title] and [details] (redix-app #103); [editing] names the entry it changes.
  Future<Recorded> keep(Map<String, Object> body, PickedFile file, {String editing = '', String title = '', String details = ''}) => _keep(_routeOf(editing), body, file, title, details);

  /// The route that records an entry, or changes the entry [editing].
  String _routeOf(String editing) => editing.isEmpty ? 'entries' : 'entries/$editing';

  Future<Recorded> _keep(String route, Map<String, Object> body, PickedFile file, String title, String details) async {
    await _outbox.keep(projectId: projectId, route: route, body: _keptBody(route, body), file: file, title: title, details: details);
    return const Recorded(wasKept: true);
  }

  /// [body] as it is kept: a new entry with the moment it was typed, by the server's clock as the phone knows it, which the API enters it at, «وقت الإدخال», rather than
  /// when the network let it arrive (findings row 417); a change as it is, since a change never moves when its entry was entered.
  Map<String, Object> _keptBody(String route, Map<String, Object> body) => route == _routeOf('') ? {...body, 'enteredAt': _session.requests.clock.now().toUtc().toIso8601String()} : body;

  /// Sends [body] to the API, as a new entry or a change of the entry [editing]; kept on the phone with no network, its row saying [title] and [details], and never once the
  /// API answered, even with an answer that could not be read, since it may hold the entry already (Connection.whyFailed). Answers what it came to.
  Future<Recorded> record(Map<String, Object> body, {String editing = '', String title = '', String details = ''}) async {
    final route = _routeOf(editing);
    try {
      final response = await _outbox.deliver(projectId, route, body);
      final answer = answerOf(response);
      if (response.statusCode < 300) {
        return Recorded(wasOverrun: answer['isOverrun'] == true);
      }
      return Recorded(refusal: refusalOf(answer, 'expenses'), refusedColumnKey: answer.text('columnKey'));
    } on Exception catch (error) {
      debugPrint('Entry not recorded: $error');
      return _session.requests.connection.isCut ? _keep(route, body, PickedFile.none(), title, details) : const Recorded(refusal: Connection.answerNotReadKey);
    }
  }
}

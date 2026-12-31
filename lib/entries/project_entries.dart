// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import 'entry_row.dart';
import 'opened_entry.dart';

/// A project's entries, newest first (UC-037): everyone who reads the project sees them all, and only their own drafts. A row's swipe deletes one here (UC-033); what is done to an
/// entry opened on its own page is [OpenedEntry]'s (findings row 201), but the undo of its removal, which outlives that page (findings row 684).
class ProjectEntries extends ApiList<EntryRow> {
  /// The entries of the project [projectId], seen through [session].
  ProjectEntries(Session session, this.projectId) : super(session, '/projects/$projectId/entries', 'entries', EntryRow.fromJson);

  /// The project these belong to.
  final String projectId;

  /// Deletes an entry, or removes an approved one softly (redix-api #119). Returns an empty string once deleted, otherwise the word key of the refusal.
  Future<String> delete(EntryRow entry) => deleteAt('/projects/$projectId/entries/${entry.id}');

  /// Brings back [entry], an approved one removed, the undo of its removal (redix-api #119). Returns an empty string once back, otherwise the word key of the refusal.
  Future<String> restore(EntryRow entry) => change('/projects/$projectId/entries/${entry.id}/restore', {});
}

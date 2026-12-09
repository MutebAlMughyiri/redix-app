// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'entries_screen.dart';
import 'entry_row.dart';
import 'project_entries.dart';
import 'entry_card.dart';

/// An entry on a list of [project]'s [entries], framed in its status's color: tapping it opens it read only (redix-app #90), and swiping it removes it where the user may delete it (redix-api #102).
class SwipeableEntryCard extends StatelessWidget {
  /// The tile of [entry], one of [project]'s [entries], calling [onOpen] with the route that opens it and [onRemoved] once a swipe has removed it.
  const SwipeableEntryCard({super.key, required this.project, required this.entries, required this.entry, required this.onOpen, this.onRemoved = _nothing});

  /// The project.
  final Project project;

  /// Its entries.
  final ProjectEntries entries;

  /// The entry.
  final EntryRow entry;

  /// Opens a route of the project, so the screen it is on reads again what the entry changed once it comes back.
  final ValueChanged<String> onOpen;

  /// Called once a swipe has removed it; nothing unless the screen shows figures a removal changes.
  final VoidCallback onRemoved;

  static void _nothing() {}

  /// Waits for [change], a removal or its undo, and tells [onRemoved] once it is made, so a screen showing figures reads them again.
  Future<String> _changed(Future<String> change) async {
    final refusal = await change;
    if (refusal.isEmpty) {
      onRemoved();
    }
    return refusal;
  }

  @override
  Widget build(BuildContext context) => SwipeToRemove(
    rowKey: EntriesScreen.rowKey(entry.id),
    mayRemove: entry.removalRefusal(project, Words.of(context)).isEmpty,
    onRemove: () => _changed(entries.delete(entry)),
    onUndo: entry.mayRestoreIn(project) ? () => _changed(entries.restore(entry)) : SwipeToRemove.noUndo,
    side: entry.status.sideIn(context),
    child: EntryCard(entry: entry, onTap: () => onOpen(EntriesScreen.entryPathOf(project.id, entry))),
  );
}

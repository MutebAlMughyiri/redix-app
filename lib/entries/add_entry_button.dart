// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../structure/category.dart';
import '../ui/act_once.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'add_entry_screen.dart';
import 'entry_tables.dart';

/// «إضافة قيد» at the top of a report screen, once and never beside its rows (redix-api #228, the owner 28 Dec 2026): it opens Add entry kept to the screen's tables,
/// [side]'s, the item [itemId]'s or the one table [tableId], starting in the first of them on offer, as the web's does. It is gray with the reason when there is
/// none: the project finished, [side]'s permission lacking, or the screen's tables stopped.
class AddEntryButton extends StatefulWidget {
  /// The button keyed [buttonKey] of [project], opening Add entry on those of [tables] on [side], of the item [itemId] and the one [tableId], each empty for any.
  const AddEntryButton({super.key, required this.buttonKey, required this.project, required this.tables, required this.side, this.itemId = '', this.tableId = ''});

  /// The button's key; its + and label take their parts of it.
  final Key buttonKey;

  /// The project.
  final Project project;

  /// The tables on offer, as Add entry lists them.
  final EntryTables tables;

  /// The side of the screen's tables, whose permission the gray button names.
  final Side side;

  /// The item whose tables the screen shows; empty for a side's screen.
  final String itemId;

  /// The one table the screen shows, a contract's; empty for more.
  final String tableId;

  @override
  State<AddEntryButton> createState() => _AddEntryButtonState();
}

class _AddEntryButtonState extends State<AddEntryButton> {
  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
  }

  /// Why the button is gray while [table] is the one it would open on: the project finished, the side's permission lacking, or no table of the screen on offer;
  /// empty while it opens.
  String _reasonFor(EntryTable table, Words words) {
    final refusal = widget.project.refusal(widget.side.recordedWith, words);
    return refusal.isEmpty && table.isNone ? words.categoriesDisabled : refusal;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.tables,
    builder: (context, _) {
      final scope = EntryScope(side: widget.side.name, itemId: widget.itemId, tableId: widget.tableId);
      final table = widget.tables.firstOf(scope.holds);
      final reason = widget.tables.waitsForItsFirstAnswer ? '' : _reasonFor(table, Words.of(context));
      final key = widget.buttonKey;
      return Tooltip(
        message: reason,
        child: ActOnce(
          builder: (once) => FilledButton.icon(
            key: key,
            icon: Icon(Icons.add, key: key.icon),
            label: Text(Words.of(context).entriesNew, key: key.label),
            onPressed: table.isNone || reason.isNotEmpty ? null : once(() => context.push(AddEntryScreen.scopedPathOf(widget.project.id, scope), extra: widget.project)),
          ),
        ),
      );
    },
  );
}

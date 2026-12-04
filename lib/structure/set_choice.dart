// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'column_sets.dart';
import 'set_columns_screen.dart';

/// The choice of a table's columns among a project's column sets (redix-api #193, R23): the one field every form of a table asks it with. A new set is added right there, opens on
/// its columns, and is the one chosen on coming back (R46, R57).
class SetChoice extends StatelessWidget {
  /// The choice keyed [key], each set in it keyed by [optionKey], standing at the set [chosen] among [sets] of [project], calling [onChanged] with another; a new set is offered the
  /// name [offeredName] gives.
  const SetChoice({required Key super.key, required this.optionKey, required this.project, required this.sets, required this.chosen, required this.offeredName, required this.onChanged});

  /// The key of the set with an id, among the choices.
  final Key Function(String id) optionKey;

  /// The project.
  final Project project;

  /// Its column sets.
  final ColumnSets sets;

  /// The set chosen; empty while the project has none.
  final String chosen;

  /// The name a new set starts with (R58).
  final String Function() offeredName;

  /// Called with the set chosen instead.
  final ValueChanged<String> onChanged;

  /// Asks the new set's name, then opens its columns, chosen.
  Future<void> _add(BuildContext context) async {
    final words = Words.of(context);
    var added = '';
    await showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.columnsNewSet,
        label: words.columnSetsName,
        saveLabel: words.columnsSave,
        name: offeredName(),
        onSave: (name) async {
          final refusal = await sets.add(name);
          added = refusal.isEmpty ? sets.addedId : '';
          return refusal;
        },
      ),
    );
    if (added.isNotEmpty && context.mounted) {
      onChanged(added);
      await context.push(SetColumnsScreen.pathOf(project.id, added), extra: project);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sets,
    builder: (context, _) {
      final words = Words.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sets.all.isNotEmpty)
            DropdownButtonFormField<String>(
              key: key.field,
              initialValue: chosen,
              isExpanded: true,
              decoration: InputDecoration(labelText: words.columnsTitle),
              items: [
                for (final set in sets.all)
                  DropdownMenuItem(
                    key: optionKey(set.id),
                    value: set.id,
                    child: Text(set.name, key: optionKey(set.id).label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => onChanged(id ?? chosen),
            ),
          TextButton.icon(
            key: addKeyOf(key),
            icon: Icon(Icons.add, key: addKeyOf(key).icon),
            label: Text(sets.all.isEmpty ? words.columnsAddHere : words.columnsNewSet, key: addKeyOf(key).label),
            onPressed: project.mayChangeStructure ? () => _add(context) : null,
          ),
        ],
      );
    },
  );

  /// The button that adds a set, of the choice keyed [key].
  static Key addKeyOf(Key? key) => ValueKey((key, 'add'));
}

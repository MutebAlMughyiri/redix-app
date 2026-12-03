// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'column_sets.dart';

/// The choice of a table's columns among a project's column sets (redix-api #193, R23): the one field every form of a table asks it with.
class SetChoice extends StatelessWidget {
  /// The choice keyed [key], each set in it keyed by [optionKey], standing at the set [chosen] among [sets], calling [onChanged] with another.
  const SetChoice({required Key super.key, required this.optionKey, required this.sets, required this.chosen, required this.onChanged});

  /// The key of the set with an id, among the choices.
  final Key Function(String id) optionKey;

  /// The project's column sets.
  final ColumnSets sets;

  /// The set chosen.
  final String chosen;

  /// Called with the set chosen instead.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: key.field,
    initialValue: chosen,
    isExpanded: true,
    decoration: InputDecoration(labelText: Words.of(context).columnsTitle),
    items: [
      for (final set in sets.all)
        DropdownMenuItem(
          key: optionKey(set.id),
          value: set.id,
          child: Text(set.name, key: optionKey(set.id).label, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (id) => onChanged(id ?? chosen),
  );
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../entries/add_entry_keys.dart';
import '../format/date_format.dart';
import '../structure/project_column.dart';
import '../structure/column_holds.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';

/// The field of a column that keeps a value of its own (FR-41, redix-api #129, R3), drawn from what it holds: a list a dropdown of its choices, the entry's own stopped one among
/// them (redix-api #193, D4), called [label], which marks one its table requires (redix-api #196 R8).
class ColumnValueField extends StatelessWidget {
  /// The field of [column] called [label], showing [value], with [error] saying what is wrong, answering [onChanged] and choosing a date with [onChooseDate].
  const ColumnValueField({super.key, required this.column, required this.label, required this.value, required this.error, required this.onChanged, required this.onChooseDate});

  /// The column.
  final ProjectColumn column;

  /// What the field is called.
  final String label;

  /// Its value so far; empty for none.
  final String value;

  /// What is wrong with it; empty when nothing is.
  final String error;

  /// Called with the new value.
  final ValueChanged<String> onChanged;

  /// Opens a date picker from the date given, calling back with the date chosen.
  final void Function(DateTime current, ValueChanged<DateTime> onChosen) onChooseDate;

  @override
  Widget build(BuildContext context) {
    final fieldKey = AddEntryKeys.columnKey(column.key);
    final decoration = InputDecoration(labelText: label, errorText: error.isEmpty ? null : error);
    return switch (column.holds) {
      ColumnHolds.list => DropdownButtonFormField<String>(
        key: fieldKey,
        isExpanded: true,
        initialValue: value.isEmpty ? null : value,
        decoration: decoration,
        items: [
          for (final choice in column.offeredTo(value))
            DropdownMenuItem(key: AddEntryKeys.columnOptionKey(column.key, choice.id), value: choice.id, child: Text(choice.name, key: AddEntryKeys.columnOptionKey(column.key, choice.id).label, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (chosen) => onChanged(chosen ?? ''),
      ),
      ColumnHolds.date => PickerField(
        key: fieldKey,
        label: label,
        value: value.isEmpty ? '' : formatDate(DateTime.parse(value)),
        onTap: () => onChooseDate(value.isEmpty ? DateTime.now() : DateTime.parse(value), (date) => onChanged(apiDate(date))),
      ),
      ColumnHolds.number || ColumnHolds.money => TextFormField(key: fieldKey, initialValue: column.holds.toSend(value), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: decoration, onChanged: onChanged),
      ColumnHolds.text || ColumnHolds.toggle || ColumnHolds.entryDate || ColumnHolds.movement || ColumnHolds.entryAmount || ColumnHolds.description || ColumnHolds.supplier ||
          ColumnHolds.account || ColumnHolds.paymentMethod || ColumnHolds.agreement || ColumnHolds.file =>
        TextFormField(key: fieldKey, initialValue: value, decoration: decoration, onChanged: onChanged),
    };
  }
}

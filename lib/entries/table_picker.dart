// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../words/words.dart';
import 'entry_tables.dart';
import '../ui/picker_sheet.dart';
import 'table_sheet.dart';

/// The field that chooses the table an expense goes into (redix-app #84), opening a sheet of every table on offer: by category, each item with its general table first and its
/// named tables and contracts under it, with a search over the items' and the tables' names.
class TablePicker extends StatelessWidget {
  /// The field showing [chosen], choosing among those of [tables] that [keeps] holds and answering [onChanged].
  const TablePicker({super.key, required this.tables, required this.chosen, required this.onChanged, this.keeps = _every});

  /// What is on offer.
  final EntryTables tables;

  /// The table chosen; none yet when its id is empty.
  final EntryTable chosen;

  /// Called with the table chosen.
  final ValueChanged<EntryTable> onChanged;

  /// Which tables are offered, for a screen that takes only some.
  final bool Function(EntryTable table) keeps;

  static bool _every(EntryTable table) => true;

  /// The choice of the table [id].
  static Key optionKey(String id) => Key('tablePicker.option.$id');

  /// The search field, in the sheet.
  static const searchKey = Key('tablePicker.search');

  /// The line that says nothing matches the search.
  static const noMatchKey = Key('tablePicker.noMatch');

  /// The name of the item [id] that takes no purchase, shown without a table to choose.
  static Key itemKey(String id) => Key('tablePicker.item.$id');

  /// The heading of the category [name].
  static Key categoryKey(String name) => Key('tablePicker.category.$name');

  Future<void> _choose(BuildContext context) async {
    final picked = await showPickerSheet<EntryTable>(context, (_) => TableSheet(tables: tables, keeps: keeps));
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) => PickerField(key: key.field, label: Words.of(context).entriesTable, value: chosen.label, onTap: () => _choose(context));
}

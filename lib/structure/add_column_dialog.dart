// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'column_switches.dart';
import 'columns.dart';
import 'project_lists.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// What a new column may hold: what it holds, its list when it offers one, and what it is called.
typedef _Held = ({ColumnHolds holds, String listId, String name});

/// Asks for a new column (FR-41, redix-api #193): its name, what it holds, which never changes after, whether entry requires it, and whether it prints.
class AddColumnDialog extends StatefulWidget {
  /// The dialog adding a column to [columns], which may offer one of [lists].
  const AddColumnDialog({super.key, required this.columns, required this.lists});

  /// The set's columns the new one joins.
  final Columns columns;

  /// The project's lists.
  final ProjectLists lists;

  @override
  State<AddColumnDialog> createState() => _AddColumnDialogState();
}

class _AddColumnDialogState extends State<AddColumnDialog> {
  final _name = TextEditingController();
  _Held _held = (holds: ColumnHolds.text, listId: '', name: '');
  var _isRequired = false;
  var _showInReports = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// What a new column may hold, grouped as the web's choice groups it (redix-api #193, R3): values; lists, the project's own by name then what the project keeps; and the rest
  /// of the entry. Each group by its word's key.
  Map<String, List<_Held>> _groups(Words words) {
    List<_Held> of(List<ColumnHolds> all) => [for (final holds in all) (holds: holds, listId: '', name: words.text(holds.wordKey))];
    return {
      'columns.holdsValues': of(const [ColumnHolds.text, ColumnHolds.number, ColumnHolds.money, ColumnHolds.date]),
      'columns.holdsLists': [
        for (final list in widget.lists.all) (holds: ColumnHolds.list, listId: list.id, name: list.name),
        ...of(const [ColumnHolds.supplier, ColumnHolds.account, ColumnHolds.paymentMethod, ColumnHolds.agreement]),
      ],
      'columns.holdsEntry': of(const [ColumnHolds.description, ColumnHolds.file]),
    };
  }

  static String _valueOf(_Held held) => held.listId.isEmpty ? held.holds.name : held.listId;

  DropdownMenuItem<String> _heading(String wordKey, Words words) => DropdownMenuItem(
    key: SetColumnsScreen.holdsGroupKey(wordKey),
    value: wordKey,
    enabled: false,
    child: Text(words.text(wordKey), key: SetColumnsScreen.holdsGroupKey(wordKey).label, style: Theme.of(context).textTheme.titleSmall),
  );

  DropdownMenuItem<String> _option(_Held held) {
    final value = _valueOf(held);
    final taken = widget.columns.holdFact(held.holds);
    return DropdownMenuItem(
      key: SetColumnsScreen.holdsOptionKey(value),
      value: value,
      enabled: !taken,
      child: Text(held.name, key: SetColumnsScreen.holdsOptionKey(value).label, overflow: TextOverflow.ellipsis, style: taken ? TextStyle(color: Theme.of(context).disabledColor) : null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final groups = _groups(words);
    final offered = groups.values.expand((group) => group);
    return ChangeDialog(
      title: words.columnsNew,
      saveLabel: words.columnsNew,
      onSave: () => widget.columns.add(_name.text, _held.holds, listId: _held.listId, isRequired: _isRequired, showInReports: _showInReports),
      children: [
        TextField(
          key: SetColumnsScreen.columnNameKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.columnsName),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: SetColumnsScreen.holdsKey,
          initialValue: _valueOf(_held),
          isExpanded: true,
          decoration: InputDecoration(labelText: words.columnsHolds),
          items: [
            for (final MapEntry(key: wordKey, value: group) in groups.entries) ...[_heading(wordKey, words), for (final held in group) _option(held)],
          ],
          onChanged: (value) => setState(() => _held = offered.firstWhere((held) => _valueOf(held) == value)),
        ),
        const SizedBox(height: 4),
        Text(words.columnsHoldsTaken, key: SetColumnsScreen.holdsTakenKey, style: Theme.of(context).textTheme.bodySmall),
        ColumnSwitches(
          isRequired: _isRequired,
          showInReports: _showInReports,
          onRequired: (value) => setState(() => _isRequired = value),
          onShowInReports: (value) => setState(() => _showInReports = value),
        ),
      ],
    );
  }
}

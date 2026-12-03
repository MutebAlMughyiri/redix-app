// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'column_switches.dart';
import 'columns.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// Changes a column (redix-api #193): its name and, but for the date and the amount, whether entry requires it and whether it prints. What it holds never changes; a list's choices
/// are shown, and changed in Lists.
class EditColumnDialog extends StatefulWidget {
  /// The dialog changing [column] through [columns].
  const EditColumnDialog({super.key, required this.column, required this.columns});

  /// The column to change.
  final SetColumn column;

  /// The way to change it.
  final Columns columns;

  @override
  State<EditColumnDialog> createState() => _EditColumnDialogState();
}

class _EditColumnDialogState extends State<EditColumnDialog> {
  late final _name = TextEditingController(text: widget.column.name);
  late var _isRequired = widget.column.isRequired;
  late var _showInReports = widget.column.showInReports;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final column = widget.column;
    final small = Theme.of(context).textTheme.bodySmall;
    return ChangeDialog(
      title: words.columnsEdit,
      saveLabel: words.columnsSave,
      onSave: () => widget.columns.edit(column, _name.text, isRequired: _isRequired, showInReports: _showInReports),
      children: [
        TextField(
          key: SetColumnsScreen.columnNameKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.columnsName),
        ),
        ColumnSwitches(
          isRequired: _isRequired,
          showInReports: _showInReports,
          isFixed: column.holds.isFixed,
          onRequired: (value) => setState(() => _isRequired = value),
          onShowInReports: (value) => setState(() => _showInReports = value),
        ),
        if (column.choices.isNotEmpty) Text('${words.columnsChoices}: ${partsLine([for (final choice in column.choices) choice.labelIn(words)])}', key: SetColumnsScreen.choicesKey, style: small),
        if (column.holds.isFixed) Text(words.columnsFixedColumn, key: SetColumnsScreen.fixedColumnKey, style: small),
      ],
    );
  }
}

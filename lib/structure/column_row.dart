// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../ui/app_color.dart';
import '../ui/drag_handle.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../words/words.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// One column on the list: its name, what it holds, a handle to drag it and a way to change it; the date and the amount are marked fixed, and any other is removed by a swipe
/// (redix-api #102, #193).
class ColumnRow extends StatelessWidget {
  /// The row of [column], offering the list named [listName] when it offers one, at [index] of the list, with its controls when [mayChange], calling [onEdit].
  const ColumnRow({super.key, required this.column, required this.listName, required this.index, required this.mayChange, required this.onEdit});

  /// The column this row shows.
  final SetColumn column;

  /// The name of the list it offers; empty for a column that offers none.
  final String listName;

  /// Its place in the list, for dragging.
  final int index;

  /// Whether the signed-in user may change it now.
  final bool mayChange;

  /// Called when Edit is tapped.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final held = words.text(column.holds.wordKey);
    final details = [
      if (listName.isEmpty) held else '$held: $listName',
      if (column.isRequired) words.columnsRequired else words.columnsOptional,
      if (column.showInReports) words.columnsInReports,
    ];
    return ListTile(
      key: SetColumnsScreen.rowKey(column.id).body,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 4, 0),
      leading: mayChange ? DragHandle(key: SetColumnsScreen.handleKey(column.id), index: index) : null,
      title: Text(column.name, key: SetColumnsScreen.nameKey(column.id)),
      subtitle: Text(partsLine(details), key: SetColumnsScreen.detailsKey(column.id)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (column.holds.isFixed) Text(words.columnsFixed, key: SetColumnsScreen.chipKey(column.id), style: TextStyle(color: AppColor.quiet.of(context))),
          if (mayChange) rowMenu(SetColumnsScreen.menuKey(column.id), [rowMenuItem(SetColumnsScreen.editKey, words.columnsEdit, onEdit)]),
        ],
      ),
    );
  }
}

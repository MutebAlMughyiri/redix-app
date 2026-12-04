// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/app_color.dart';
import '../ui/drag_handle.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// One column on the list (redix-api #193): its name, a tap renaming it, what it holds, a handle to drag it, and, but for a fixed one, its two switches, one tap each (R56).
class ColumnRow extends StatelessWidget {
  /// The row of [column], offering the list named [listName] when it offers one, at [index] of the list, with its controls when [mayChange], calling [onRename], and [onSwitch] with
  /// its two switches as they become.
  const ColumnRow({super.key, required this.column, required this.listName, required this.index, required this.mayChange, required this.onRename, required this.onSwitch});

  /// The column this row shows.
  final SetColumn column;

  /// The name of the list it offers; empty for a column that offers none.
  final String listName;

  /// Its place in the list, for dragging.
  final int index;

  /// Whether the signed-in user may change it now.
  final bool mayChange;

  /// Called when the row is tapped.
  final VoidCallback onRename;

  /// Called when a switch is tapped.
  final void Function({required bool isRequired, required bool showInReports}) onSwitch;

  Widget _switch(Key key, String label, {required bool isOn, required ValueChanged<bool> onChanged}) =>
      FilterChip(key: key, label: Text(label, key: key.label), selected: isOn, onSelected: mayChange ? onChanged : null);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final held = words.text(column.holds.wordKey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: SetColumnsScreen.rowKey(column.id).body,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: mayChange ? DragHandle(key: SetColumnsScreen.handleKey(column.id), index: index) : null,
          title: Text(column.name, key: SetColumnsScreen.nameKey(column.id)),
          subtitle: Text(listName.isEmpty ? held : '$held: $listName', key: SetColumnsScreen.detailsKey(column.id)),
          trailing: column.holds.isFixed ? Text(words.columnsFixed, key: SetColumnsScreen.chipKey(column.id), style: TextStyle(color: AppColor.quiet.of(context))) : null,
          onTap: mayChange ? onRename : null,
        ),
        if (!column.holds.isFixed)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Wrap(
              spacing: 8,
              children: [
                _switch(
                  SetColumnsScreen.requiredKey(column.id),
                  words.columnsRequired,
                  isOn: column.isRequired,
                  onChanged: (isOn) => onSwitch(isRequired: isOn, showInReports: column.showInReports),
                ),
                _switch(
                  SetColumnsScreen.reportsKey(column.id),
                  words.columnsInReports,
                  isOn: column.showInReports,
                  onChanged: (isOn) => onSwitch(isRequired: column.isRequired, showInReports: isOn),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

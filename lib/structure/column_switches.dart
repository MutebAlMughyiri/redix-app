// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'set_columns_screen.dart';

/// Whether entry requires a column and whether it prints, as the dialogs that add one and change one ask it; gray for the date and the amount, which are always both (R7).
class ColumnSwitches extends StatelessWidget {
  /// The switches standing at [isRequired] and [showInReports], gray when [isFixed], calling [onRequired] and [onShowInReports].
  const ColumnSwitches({super.key, required this.isRequired, required this.showInReports, this.isFixed = false, required this.onRequired, required this.onShowInReports});

  /// Whether entry requires it.
  final bool isRequired;

  /// Whether it prints.
  final bool showInReports;

  /// True for a column that is always both.
  final bool isFixed;

  /// Called with whether entry requires it now.
  final ValueChanged<bool> onRequired;

  /// Called with whether it prints now.
  final ValueChanged<bool> onShowInReports;

  Widget _switch(Key key, String label, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
    key: key,
    contentPadding: EdgeInsets.zero,
    title: Text(label, key: key.title),
    value: value,
    onChanged: isFixed ? null : onChanged,
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      children: [
        _switch(SetColumnsScreen.requiredKey, words.columnsRequired, isRequired, onRequired),
        _switch(SetColumnsScreen.showInReportsKey, words.columnsShowInReports, showInReports, onShowInReports),
      ],
    );
  }
}

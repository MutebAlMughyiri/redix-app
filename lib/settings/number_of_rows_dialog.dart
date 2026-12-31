// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Settings › Number of rows (the owner, 30 Dec 2026, redix-api #235 R9 to R11): how many rows each of the person's lists reads at a time, in the app and on the web,
/// typed as a whole number above zero, 50 kept for any larger.
class NumberOfRowsDialog extends StatefulWidget {
  /// The dialog changing [session]'s user's number of rows.
  const NumberOfRowsDialog({super.key, required this.session});

  /// The session whose user's number of rows changes.
  final Session session;

  @override
  State<NumberOfRowsDialog> createState() => _NumberOfRowsDialogState();
}

class _NumberOfRowsDialogState extends State<NumberOfRowsDialog> {
  late final _number = TextEditingController(text: '${widget.session.mine.numberOfRows}');

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.sharedSettingsNumberOfRows,
      saveLabel: words.usersSave,
      onSave: () => widget.session.mine.keepNumberOfRows(_number.text),
      children: [
        TextField(
          key: SharedSettingsScreen.numberOfRowsFieldKey,
          controller: _number,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: words.sharedSettingsNumberOfRows, helperText: words.sharedSettingsNumberOfRowsHint, helperMaxLines: 3),
        ),
      ],
    );
  }
}

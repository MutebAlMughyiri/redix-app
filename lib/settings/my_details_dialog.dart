// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../ui/app_gap.dart';
import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Settings › «اسمي وجوالي» (redix-api #190 R2, D12): the user's own name, their email when left empty, and the mobile that signs in too.
class MyDetailsDialog extends StatefulWidget {
  /// The dialog changing [session]'s user.
  const MyDetailsDialog({super.key, required this.session});

  /// The session whose user's details change.
  final Session session;

  @override
  State<MyDetailsDialog> createState() => _MyDetailsDialogState();
}

class _MyDetailsDialogState extends State<MyDetailsDialog> {
  late final _name = TextEditingController(text: widget.session.mine.displayName);
  late final _mobile = TextEditingController(text: widget.session.mine.mobile);

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.settingsMyDetails,
      saveLabel: words.usersSave,
      onSave: () => widget.session.mine.keepDetails(_name.text, _mobile.text),
      children: [
        TextField(
          key: SharedSettingsScreen.myNameKey,
          controller: _name,
          decoration: InputDecoration(labelText: words.usersName),
        ),
        const SizedBox(height: AppGap.large),
        TextField(
          key: SharedSettingsScreen.myMobileKey,
          controller: _mobile,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: words.usersMobile),
        ),
      ],
    );
  }
}

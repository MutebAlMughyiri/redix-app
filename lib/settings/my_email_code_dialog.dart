// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/code_countdown.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../ui/app_gap.dart';
import '../ui/change_dialog.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Settings › «بريدي», its second step (redix-api #127, AC-56.1): the code sent to [email], which makes it the user's email once entered; until then the old one holds.
/// The code's time counts down from when the dialog opened, as the code was just sent, and Save grays once it is past (redix-api findings row 508).
class MyEmailCodeDialog extends StatefulWidget {
  /// The dialog confirming [email] for [session]'s user.
  const MyEmailCodeDialog({super.key, required this.session, required this.email});

  /// The session whose user's email changes.
  final Session session;

  /// The new address the code went to.
  final String email;

  @override
  State<MyEmailCodeDialog> createState() => _MyEmailCodeDialogState();
}

class _MyEmailCodeDialogState extends State<MyEmailCodeDialog> {
  final _code = TextEditingController();
  final _sentAt = DateTime.now();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return CodeCountdown(
      timeLeft: () => _sentAt.add(config.codeLifetime).difference(DateTime.now()),
      lineKey: SharedSettingsScreen.myEmailTimerKey,
      builder: (line, open) => ChangeDialog(
        title: words.settingsMyEmail,
        saveLabel: words.usersSave,
        onSave: () => widget.session.mine.confirmEmail(widget.email, _code.text),
        canSave: open,
        children: [
          Text(words.settingsEmailConfirm.fill([widget.email]), key: SharedSettingsScreen.myEmailSentToKey),
          const SizedBox(height: AppGap.small),
          line,
          const SizedBox(height: AppGap.large),
          TextField(
            key: SharedSettingsScreen.myEmailCodeKey,
            controller: _code,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: words.authCode),
          ),
        ],
      ),
    );
  }
}

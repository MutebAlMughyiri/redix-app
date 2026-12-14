// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'email_choices.dart';
import 'shared_settings_screen.dart';

/// Shared settings › «البريد الإلكتروني» (redix-api #124 R7, UC-077 R2): what it is for, why only the welcome is mailed while the address is unproven, and a switch for
/// each kind the bell tells, named as the bell names it.
class EmailsDialog extends StatefulWidget {
  /// The dialog changing [choices].
  const EmailsDialog({super.key, required this.choices});

  /// The choices it changes.
  final EmailChoices choices;

  @override
  State<EmailsDialog> createState() => _EmailsDialogState();
}

class _EmailsDialogState extends State<EmailsDialog> {
  late final _kinds = {...widget.choices.value.kinds};

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.emailsTitle,
      saveLabel: words.emailsSave,
      onSave: () => widget.choices.keep(_kinds),
      children: [
        Text(words.emailsExplain, key: SharedSettingsScreen.emailsExplainKey),
        if (!widget.choices.value.isProven) Text(words.emailsNotProven, key: SharedSettingsScreen.emailsNotProvenKey),
        for (final choice in _kinds.entries)
          SwitchListTile(
            key: SharedSettingsScreen.emailKindKey(choice.key),
            contentPadding: EdgeInsets.zero,
            title: Text(words.text('notifications.${choice.key}'), key: SharedSettingsScreen.emailKindKey(choice.key).title),
            value: choice.value,
            onChanged: (byEmail) => setState(() => _kinds[choice.key] = byEmail),
          ),
      ],
    );
  }
}

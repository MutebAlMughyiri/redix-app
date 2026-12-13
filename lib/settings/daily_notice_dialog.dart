// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'daily_notice.dart';
import 'shared_settings_screen.dart';

/// Shared settings › «تنبيه سحوبات اليوم» (redix-api #121 R5, UC-076 R6): what it is for, whether it is on, and its time, chosen on the phone's clock.
class DailyNoticeDialog extends StatefulWidget {
  /// The dialog changing [notice].
  const DailyNoticeDialog({super.key, required this.notice});

  /// The setting it changes.
  final DailyNotice notice;

  @override
  State<DailyNoticeDialog> createState() => _DailyNoticeDialogState();
}

class _DailyNoticeDialogState extends State<DailyNoticeDialog> {
  late var _isOn = widget.notice.value.isOn;
  late var _at = widget.notice.value.at;

  Future<void> _pickTime() async {
    final parts = _at.split(':');
    final chosen = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])));
    if (chosen != null && mounted) {
      setState(() => _at = '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.dailyNoticeTitle,
      saveLabel: words.dailyNoticeSave,
      onSave: () => widget.notice.keep(DailyNoticeSetting(isOn: _isOn, at: _at)),
      children: [
        Text(words.dailyNoticeExplain, key: SharedSettingsScreen.dailyNoticeExplainKey),
        SwitchListTile(
          key: SharedSettingsScreen.dailyNoticeOnKey,
          contentPadding: EdgeInsets.zero,
          title: Text(words.dailyNoticeOn, key: SharedSettingsScreen.dailyNoticeOnKey.title),
          value: _isOn,
          onChanged: (on) => setState(() => _isOn = on),
        ),
        ListTile(
          key: SharedSettingsScreen.dailyNoticeAtKey,
          contentPadding: EdgeInsets.zero,
          title: Text(words.dailyNoticeAt, key: SharedSettingsScreen.dailyNoticeAtKey.title),
          trailing: Text(_at, key: SharedSettingsScreen.dailyNoticeAtKey.trailing),
          onTap: _pickTime,
        ),
      ],
    );
  }
}

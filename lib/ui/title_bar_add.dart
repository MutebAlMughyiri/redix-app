// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import 'part_keys.dart';

/// A screen's add action in its title bar, for what is added rarely (redix-app #101, #106): a plus beside the title, while [BottomButton] holds a screen's main action.
/// Without the permission it shows grayed, never hidden, saying why beside its name when held (redix-api #208 R1, D14).
class TitleBarAdd extends StatelessWidget {
  /// The plus keyed [buttonKey], saying [tooltip] when held, doing [onPressed]; gray while [reason] says why it may not.
  const TitleBarAdd({required this.buttonKey, required this.tooltip, required this.onPressed, this.reason = '', super.key});

  /// The button's key; its icon takes its part of it.
  final Key buttonKey;

  /// What adding adds, in words.
  final String tooltip;

  /// The action; null grays the button, as Flutter's own buttons do.
  final VoidCallback? onPressed;

  /// Why the user may not add, which grays the button; empty while they may.
  final String reason;

  @override
  Widget build(BuildContext context) => IconButton(
    key: buttonKey,
    tooltip: partsLine([tooltip, reason]),
    icon: Icon(Icons.add, key: buttonKey.icon),
    onPressed: reason.isEmpty ? onPressed : null,
  );
}

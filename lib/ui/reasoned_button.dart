// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'part_keys.dart';

/// A Material button's constructor: [TextButton.new], [OutlinedButton.new], [FilledButton.new] or [FilledButton.tonal].
typedef ButtonMaker = Widget Function({Key? key, ButtonStyle? style, required VoidCallback? onPressed, required Widget child});

/// The button [button] makes, keyed [key] and saying [label], which does [onPressed] while [reason] is empty and otherwise stands gray, saying
/// [reason] when touched and held (redix-api #208 R1, R7, D14): the one owner of a control drawn gray with why. A null [onPressed], an action
/// running ([ActOnce]), grays it too. A [label] longer than [maxLines] lines, when given, ends in an ellipsis.
Widget reasonedButton(ButtonMaker button, Key key, String label, VoidCallback? onPressed, {required String reason, ButtonStyle? style, int? maxLines}) => Tooltip(
  message: reason,
  child: button(
    key: key,
    style: style,
    onPressed: reason.isEmpty ? onPressed : null,
    child: Text(label, key: key.label, maxLines: maxLines, overflow: maxLines == null ? null : TextOverflow.ellipsis),
  ),
);

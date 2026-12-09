// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'part_keys.dart';
import 'act_once.dart';

/// A screen's main action: one full-width filled button at its bottom, the same on every screen (the owner, 8 Nov 2026; issue #85). A screen with two main actions, as
/// Accounts' Transfer and Update (redix-app #89, D21), gives the second as [second]: it sits beside the first, tonal, and the two never run together. Its word says what
/// it does, alone; only a button that adds keeps a + before its word, as «إضافة قيد» does (redix-app #110, the owner's D2 of 28 Nov 2026).
class BottomButton extends StatelessWidget {
  /// The button keyed [buttonKey], saying [label], and [second] beside it when it has one.
  const BottomButton({required this.buttonKey, required this.label, required this.onPressed, this.reason = '', this.second = BottomAction.none, super.key})
    : adds = false;

  /// The button keyed [buttonKey] that adds what [label] says, with a + before it, and [second] beside it when it has one, which adds too.
  const BottomButton.add({required this.buttonKey, required this.label, required this.onPressed, this.reason = '', this.second = BottomAction.none, super.key})
    : adds = true;

  /// The button's key; its + and label take their parts of it.
  final Key buttonKey;

  /// What the button does, in words.
  final String label;

  /// The action; null grays the button, as Flutter's own buttons do, and so does a tap until the action ends.
  final TapAction? onPressed;

  /// Why the user may not do it, which grays the button and shows on a long press (redix-api #208 R1, D14); empty while they may.
  final String reason;

  /// True when the screen's actions add, which a + before each word says.
  final bool adds;

  /// The action beside it; [BottomAction.none] for a screen with one.
  final BottomAction second;

  /// The bar at the screen's bottom that holds its main actions.
  static const barKey = Key('bottom.bar');

  @override
  Widget build(BuildContext context) => SafeArea(
    key: barKey,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: ActOnce(
        builder: (once) {
          Widget? plus(Key key) => adds ? Icon(Icons.add, key: key.icon) : null;
          final first = Tooltip(
            message: reason,
            child: FilledButton.icon(key: buttonKey, icon: plus(buttonKey), label: Text(label, key: buttonKey.label), onPressed: reason.isEmpty ? once(onPressed) : null),
          );
          if (second.isNone) {
            return first;
          }
          return Row(
            spacing: 8,
            children: [
              Expanded(child: first),
              Expanded(
                child: Tooltip(
                  message: second.reason,
                  child: FilledButton.tonalIcon(
                    key: second.key,
                    icon: plus(second.key),
                    label: Text(second.label, key: second.key.label),
                    onPressed: second.reason.isEmpty ? once(second.onPressed) : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// The second action of a screen's bottom bar.
class BottomAction {
  /// The action keyed [key], saying [label], doing [onPressed]; null or a [reason] grays it, as the first's does.
  const BottomAction({required this.key, required this.label, required this.onPressed, this.reason = ''});

  /// No second action.
  static const none = BottomAction(key: Key('bottom.none'), label: '', onPressed: null);

  /// The button's key; its label takes its part of it.
  final Key key;

  /// What it does, in words.
  final String label;

  /// The action; null grays it.
  final TapAction? onPressed;

  /// Why the user may not do it, which grays it; empty while they may.
  final String reason;

  /// True for [none].
  bool get isNone => label.isEmpty;
}

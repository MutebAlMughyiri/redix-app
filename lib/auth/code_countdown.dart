// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';

import '../ui/form_error.dart';
import '../words/word_fill.dart';
import '../words/words.dart';

/// The line under a code that counts down, each second, how long it may still be typed, and once that is past says it has expired, in the refusal's style
/// (the owner, 11 Dec 2026). Sign-in and Settings › «بريدي» both hold it, so the two count alike (redix-api findings row 508).
class CodeCountdown extends StatefulWidget {
  /// The line keyed [lineKey], counting [timeLeft] down; [builder] places it, and grays what sends the code once it is not open.
  const CodeCountdown({super.key, required this.timeLeft, required this.lineKey, required this.builder});

  /// How long the code may still be typed, read again each second.
  final Duration Function() timeLeft;

  /// The line's key, on the screen that holds it.
  final Key lineKey;

  /// What holds the [line], given whether the code may still be typed.
  final Widget Function(Widget line, bool open) builder;

  @override
  State<CodeCountdown> createState() => _CodeCountdownState();
}

class _CodeCountdownState extends State<CodeCountdown> {
  late final Timer _ticking;

  @override
  void initState() {
    super.initState();
    _ticking = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticking.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final left = widget.timeLeft();
    final open = left > Duration.zero;
    final line = open ? Text(words.signInCodeExpiresIn.fill([_clockOf(left)]), key: widget.lineKey) : FormError(text: words.signInCodeExpired, textKey: widget.lineKey);
    return widget.builder(line, open);
  }
}

/// [left] as minutes and seconds, the seconds rounded up, as the web's code form counts: 2:00, 1:59 ... 0:01.
String _clockOf(Duration left) {
  final seconds = (left.inMilliseconds / 1000).ceil();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

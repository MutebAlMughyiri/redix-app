// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'act_once.dart';
import 'messages.dart';
import 'part_keys.dart';

/// Show more under a list that may hold more: one button for every list, reading the next page once however quickly it is tapped again, since
/// it waits for what it asked before it may be pressed again (findings row 400); refused, it says why.
class ShowMore extends StatelessWidget {
  /// The button [buttonKey], saying [label], asking [more] for the next page.
  const ShowMore({super.key, required this.buttonKey, required this.label, required this.more});

  /// The button's key, its word's key under it.
  final Key buttonKey;

  /// The button's word.
  final String label;

  /// Reads the next page, answering a refusal's word key or none.
  final Future<String> Function() more;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: ActOnce(
      builder: (once) => TextButton(key: buttonKey, onPressed: once(() => showRefusalOf(context, more())), child: Text(label, key: buttonKey.label)),
    ),
  );
}

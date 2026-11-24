// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'part_keys.dart';

/// A [label] with its [figure], an amount as formatMoney or formatHeadlineMoney writes it, at the end of the line: the figure keyed [key], the label its label part, each in
/// the style given or the theme's (redix-api #108).
Row amountLine(Key key, String label, String figure, {TextStyle? labelStyle, TextStyle? amountStyle}) => Row(
  children: [
    Expanded(child: Text(label, key: key.label, style: labelStyle)),
    Text(figure, key: key, style: amountStyle),
  ],
);

/// A headline figure under its [label], as the home draws its surplus: the [figure], formatHeadlineMoney's, keyed [key], the label its label part, each in the style given
/// or the theme's. Under its label it has the whole line, so a long figure on a narrow phone wraps rather than overflows (redix-api findings row 392).
Column headlineFigure(Key key, String label, String figure, {TextStyle? labelStyle, TextStyle? figureStyle}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(label, key: key.label, style: labelStyle),
    Text(figure, key: key, style: figureStyle),
  ],
);

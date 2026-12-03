// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/words.dart';
import 'categories_screen.dart';

/// The side of the summary something is on, expenses or revenue (redix-api #193, R18), for the dialogs that add a category and an item.
class SideChoice extends StatelessWidget {
  /// The choice standing at [isRevenue], calling [onChanged] with the other.
  const SideChoice({super.key, required this.isRevenue, required this.onChanged});

  /// True while it stands at the revenue.
  final bool isRevenue;

  /// Called with the side chosen instead.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(words.categoriesSide, key: CategoriesScreen.sideHeadingKey, style: Theme.of(context).textTheme.titleSmall),
        SegmentedButton<bool>(
          key: CategoriesScreen.sideChoiceKey,
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: false, label: Text(words.categoriesSideExpenses, key: CategoriesScreen.sideKey(isRevenue: false))),
            ButtonSegment(value: true, label: Text(words.categoriesSideRevenue, key: CategoriesScreen.sideKey(isRevenue: true))),
          ],
          selected: {isRevenue},
          onSelectionChanged: (side) => onChanged(side.single),
        ),
      ],
    );
  }
}

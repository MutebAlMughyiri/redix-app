// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import '../words/words.dart';
import 'part_keys.dart';
import 'search_scope.dart';

/// The search icon in a screen's title bar, showing the search line and, tapped again, hiding it (the owner, 12 Nov 2026); and on a screen with filters the filter icon
/// beside it, filled while a filter is in use, so a narrowed list says so with its lines closed (redix-app #104, D7, D8, R6).
class SearchIcons extends StatelessWidget {
  /// The search icon alone.
  const SearchIcons({super.key}) : hasFilters = false, filtersInUse = false;

  /// The search icon and the filter icon, filled while [filtersInUse].
  const SearchIcons.andFilters({super.key, required this.filtersInUse}) : hasFilters = true;

  /// True on a screen with filters.
  final bool hasFilters;

  /// True while a filter differs from how the screen opens.
  final bool filtersInUse;

  /// The icon that shows the search line.
  static const searchKey = Key('searchIcons.search');

  /// The icon that shows and folds the filter line.
  static const filtersKey = Key('searchIcons.filters');

  @override
  Widget build(BuildContext context) {
    final search = ScreenSearch.of(context);
    final words = Words.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: searchKey,
          tooltip: words.commonSearch,
          isSelected: search.isOpen,
          icon: Icon(Icons.search, key: searchKey.icon),
          onPressed: search.isOpen ? search.close : search.open,
        ),
        if (hasFilters)
          IconButton(
            key: filtersKey,
            tooltip: words.commonFilter,
            isSelected: search.filtersOpen,
            icon: Icon(filtersInUse ? Icons.filter_alt : Icons.filter_alt_outlined, key: filtersKey.icon),
            onPressed: search.toggleFilters,
          ),
      ],
    );
  }
}

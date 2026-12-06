// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';

/// The choice of the main category an item is in, among those of its side, or none, so it stands alone (redix-api #193, R19): the one an item's dialogs ask.
class CategoryChoice extends StatelessWidget {
  /// The choice among the main categories of [categories] on the revenue side when [isRevenue], the expenses' otherwise, standing at [chosen] and calling [onChanged].
  const CategoryChoice({super.key, required this.categories, required this.isRevenue, required this.chosen, required this.onChanged});

  /// The project's categories.
  final Categories categories;

  /// The side whose main categories it offers.
  final bool isRevenue;

  /// The category chosen; empty for none.
  final String chosen;

  /// Called with the category chosen, empty for none.
  final ValueChanged<String> onChanged;

  DropdownMenuItem<String> _option(String id, String name) => DropdownMenuItem(
    key: CategoriesScreen.categoryOptionKey(id),
    value: id,
    child: Text(name, key: CategoriesScreen.categoryOptionKey(id).label, overflow: TextOverflow.ellipsis),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return KeyedSubtree(
      key: ValueKey(isRevenue),
      child: DropdownButtonFormField<String>(
        key: CategoriesScreen.categoryChoiceKey,
        initialValue: chosen,
        isExpanded: true,
        decoration: InputDecoration(labelText: words.categoriesMainCategory),
        items: [
          _option('', words.categoriesStandsAlone),
          for (final line in categories.ofSide(isRevenue: isRevenue))
            if (!line.standsAlone) _option(line.id, line.name),
        ],
        onChanged: (id) => onChanged(id ?? chosen),
      ),
    );
  }
}

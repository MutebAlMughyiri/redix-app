// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/app_color.dart';
import '../words/words.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'item_row.dart';

/// One line of Main categories, read only (redix-api #196 R4, G12; redix-app #126): a main category, its name strong, and how many items it holds or that it is
/// disabled. An item standing alone is its row, which the report prints as a line of its own.
class CategoryCard extends StatelessWidget {
  /// The line of [category].
  const CategoryCard({super.key, required this.category});

  /// The line this card shows.
  final Category category;

  @override
  Widget build(BuildContext context) {
    if (category.standsAlone) {
      return ItemRow(key: CategoriesScreen.itemKey(category.items.single.id), item: category.items.single);
    }
    final words = Words.of(context);
    return ListTile(
      key: CategoriesScreen.categoryTileKey(category.id),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
      title: Text(
        category.name,
        key: CategoriesScreen.categoryNameKey(category.id),
        style: TextStyle(fontWeight: FontWeight.w700, color: category.isActive ? null : AppColor.quiet.of(context)),
      ),
      subtitle: Text(
        category.isActive ? '${words.categoriesItems}: ${category.items.length}' : words.categoriesDisabled,
        key: CategoriesScreen.categoryDetailsKey(category.id),
      ),
    );
  }
}

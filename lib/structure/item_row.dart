// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories_screen.dart';
import 'category.dart';

/// One item, under its category or standing alone, read only (redix-app #126): its name and how many tables it has, or that it is disabled.
class ItemRow extends StatelessWidget {
  /// The row of [item].
  const ItemRow({super.key, required this.item});

  /// The item this row shows.
  final Item item;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListTile(
      key: CategoriesScreen.itemKey(item.id).body,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
      title: Text(item.name, key: CategoriesScreen.itemNameKey(item.id), style: AppColor.quiet.textUnless(context, item.isActive)),
      subtitle: Text(item.isActive ? words.reportsTablesCount.fill(['${item.tables.length}']) : words.categoriesDisabled, key: CategoriesScreen.itemDetailsKey(item.id)),
    );
  }
}

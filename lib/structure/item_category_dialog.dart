// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category_choice.dart';
import 'category.dart';

/// Asks which category of its side an item is in, or none, so it stands alone (redix-api #193, R19).
class ItemCategoryDialog extends StatefulWidget {
  /// The dialog moving [item] among [categories].
  const ItemCategoryDialog({super.key, required this.item, required this.categories});

  /// The item to move.
  final Item item;

  /// The project's categories.
  final Categories categories;

  @override
  State<ItemCategoryDialog> createState() => _ItemCategoryDialogState();
}

class _ItemCategoryDialogState extends State<ItemCategoryDialog> {
  late var _categoryId = widget.categories.categoryIdOf(widget.item.id);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.categoriesMainCategory,
      saveLabel: words.categoriesSave,
      onSave: () => widget.categories.moveItemTo(widget.item, _categoryId),
      children: [
        CategoryChoice(
          categories: widget.categories,
          isRevenue: widget.item.type.isRevenue,
          chosen: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
        ),
      ],
    );
  }
}

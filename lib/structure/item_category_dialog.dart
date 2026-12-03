// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';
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

  DropdownMenuItem<String> _option(String id, String name) => DropdownMenuItem(
    key: CategoriesScreen.categoryOptionKey(id),
    value: id,
    child: Text(name, key: CategoriesScreen.categoryOptionKey(id).label, overflow: TextOverflow.ellipsis),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.categoriesMainCategory,
      saveLabel: words.categoriesSave,
      onSave: () => widget.categories.moveItemTo(widget.item, _categoryId),
      children: [
        DropdownButtonFormField<String>(
          key: CategoriesScreen.categoryChoiceKey,
          initialValue: _categoryId,
          isExpanded: true,
          decoration: InputDecoration(labelText: words.categoriesMainCategory),
          items: [
            _option('', words.categoriesStandsAlone),
            for (final line in widget.categories.ofSide(isRevenue: widget.item.type.isRevenue))
              if (!line.standsAlone) _option(line.id, line.name),
          ],
          onChanged: (id) => setState(() => _categoryId = id ?? _categoryId),
        ),
      ],
    );
  }
}

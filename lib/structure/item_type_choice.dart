// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'side_choice.dart';

/// What an item is for (FR-38): its side first, expenses or revenue, then one of that side's types, for the dialogs that add an item and change its type.
class ItemTypeChoice extends StatelessWidget {
  /// The choice standing at [value], calling [onChanged] with another; of its side alone when [isOfOneSide], as an item added in a category is (redix-api #193, R19).
  const ItemTypeChoice({super.key, required this.value, required this.onChanged, this.isOfOneSide = false});

  /// The type chosen.
  final ItemType value;

  /// Called with the type chosen instead.
  final ValueChanged<ItemType> onChanged;

  /// True when the side is not asked.
  final bool isOfOneSide;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isOfOneSide) SideChoice(isRevenue: value.isRevenue, onChanged: (isRevenue) => onChanged(ItemType.values.firstWhere((type) => type.isRevenue == isRevenue))),
        Text(words.categoriesItemType, key: CategoriesScreen.typeHeadingKey, style: Theme.of(context).textTheme.titleSmall),
        RadioGroup<ItemType>(
          groupValue: value,
          onChanged: (type) => onChanged(type ?? value),
          child: Column(
            children: [
              for (final type in ItemType.values.where((type) => type.isRevenue == value.isRevenue))
                RadioListTile<ItemType>(key: CategoriesScreen.itemTypeKey(type), contentPadding: EdgeInsets.zero, value: type, title: Text(words.text(type.wordKey), key: CategoriesScreen.itemTypeKey(type).title)),
            ],
          ),
        ),
      ],
    );
  }
}

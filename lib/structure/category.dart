// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What an item is for (FR-38), as the API names it: its side of the summary (redix-api #193, R21).
enum ItemType {
  /// What is spent.
  expenses,

  /// What comes in.
  revenue,
}

/// An item (البند) under a category, as the API answers it.
class Item {
  /// The item the API describes in [json].
  Item.fromJson(Map<String, dynamic> json) : id = json['id'] as String, name = json['name'] as String;

  /// No item: the picker's choice of none.
  Item.none() : id = '', name = '';

  /// The item's id.
  final String id;

  /// The item's name, as it was typed.
  final String name;
}

/// A line of a side of a project's summary, as the API answers it (redix-api #193, R18, R19): a category (التصنيف الرئيسي) with its items, or an item standing alone.
class Category {
  /// The category the API describes in [json].
  Category.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      standsAlone = json['standsAlone'] as bool,
      items = [for (final item in json['items'] as List<dynamic>) Item.fromJson(item as Map<String, dynamic>)];

  /// The category's id, or that of the item standing alone.
  final String id;

  /// Its name, as it was typed.
  final String name;

  /// True for an item in no category, its one item.
  final bool standsAlone;

  /// Its items, in order.
  final List<Item> items;
}

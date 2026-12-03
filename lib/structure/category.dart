// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What an item is for (FR-38), as the API names it: its side of the summary (redix-api #193, R21).
enum ItemType {
  /// What is spent.
  expenses,

  /// What comes in.
  revenue;

  /// True on the revenue side of the summary.
  bool get isRevenue => this == revenue;
}

/// An item (البند) under a category, as the API answers it.
class Item {
  /// The item the API describes in [json].
  Item.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      type = ItemType.values.byName(json['type'] as String),
      isActive = json['isActive'] as bool,
      showsTablePercentages = json['showsTablePercentages'] as bool,
      tables = (json['tables'] as List<dynamic>).length;

  /// No item, for a screen whose list is not read yet.
  Item.none() : id = '', name = '', type = ItemType.expenses, isActive = false, showsTablePercentages = false, tables = 0;

  /// The item's id.
  final String id;

  /// The item's name, as it was typed.
  final String name;

  /// What it is for.
  final ItemType type;

  /// False once disabled: it disappears from entry and stays in the reports.
  final bool isActive;

  /// True when its sheet in the report calculates each table's percentage of the grand total.
  final bool showsTablePercentages;

  /// How many tables it has.
  final int tables;
}

/// A line of a side of a project's summary, as the API answers it (redix-api #193, R18, R19): a category (التصنيف الرئيسي) with its items, or an item standing alone.
class Category {
  /// The category the API describes in [json].
  Category.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      isRevenue = json['isRevenue'] as bool,
      isActive = json['isActive'] as bool,
      standsAlone = json['standsAlone'] as bool,
      items = [for (final item in json['items'] as List<dynamic>) Item.fromJson(item as Map<String, dynamic>)];

  Category._(this.id, this.name, this.isRevenue, this.isActive, this.standsAlone, this.items);

  /// The category's id, or that of the item standing alone.
  final String id;

  /// Its name, as it was typed.
  final String name;

  /// The side it is on: revenue, or expenses.
  final bool isRevenue;

  /// False once disabled: it and its items disappear from entry and stay in the reports.
  final bool isActive;

  /// True for an item in no category, its one item.
  final bool standsAlone;

  /// Its items, in order.
  final List<Item> items;

  /// The same category holding [items], for showing a new order at once.
  Category withItems(List<Item> items) => Category._(id, name, isRevenue, isActive, standsAlone, items);
}

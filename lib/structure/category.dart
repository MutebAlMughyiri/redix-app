// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'item_table_kind.dart';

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
      tables = [for (final table in json['tables'] as List<dynamic>) StructureTable.fromJson(table as Map<String, dynamic>)];

  /// No item, for a screen whose list is not read yet.
  Item.none() : id = '', name = '', type = ItemType.expenses, isActive = false, tables = const [];

  /// The item's id.
  final String id;

  /// The item's name, as it was typed.
  final String name;

  /// What it is for.
  final ItemType type;

  /// False once disabled: it disappears from entry and stays in the reports.
  final bool isActive;


  /// Its tables, in the order its sheet prints them.
  final List<StructureTable> tables;
}

/// One of an item's tables as the structure lists it (redix-api #196 R3): a chip on Items, and the project's columns it ticks, which Columns counts.
class StructureTable {
  /// The table the API describes in [json].
  StructureTable.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      kind = ItemTableKind.values.byName(json['kind'] as String),
      columnIds = [for (final tick in json['columns'] as List<dynamic>) (tick as Map<String, dynamic>)['columnId'] as String];

  /// The table's id, a contract's own.
  final String id;

  /// Its name, its item's while it has none, or the contractor's.
  final String name;

  /// What it is.
  final ItemTableKind kind;

  /// The ids of the project's columns it ticks.
  final List<String> columnIds;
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
}

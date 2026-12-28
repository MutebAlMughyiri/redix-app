// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/permission.dart';

/// The side of the summary an item is on (FR-38), as the API names it (redix-api #193 R21, #226 D0).
enum Side {
  /// What is spent.
  expenses(Permission.recordEntries),

  /// What comes in.
  revenue(Permission.recordRevenue),

  /// The partners' money, رأس المال and توزيعات الأرباح, the two items built into every project and nothing else.
  partnersEquity(Permission.recordPartnersEquity);

  const Side(this.recordedWith);

  /// The permission entering into a table on this side needs (BR-30, redix-api #226 D9), which a report screen's «إضافة قيد» names when it is gray (redix-api #228).
  final Permission recordedWith;
}

/// Which of the two items built into every project an item is, as the API names it (redix-api #226 D11); [none] for every other item.
enum BuiltIn {
  /// An item someone added.
  none,

  /// رأس المال, whose tables are the partners' capital.
  capital,

  /// توزيعات الأرباح, whose tables are what each partner took out.
  distributions,

  /// المبيعات, whose tables are what the units sold for, apart from the revenue (redix-api #229 D1).
  sales,
}

/// An item (البند) under a category, as the API answers it.
class Item {
  /// The item the API describes in [json].
  Item.fromJson(Map<String, dynamic> json) : id = json['id'] as String, name = json['name'] as String;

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

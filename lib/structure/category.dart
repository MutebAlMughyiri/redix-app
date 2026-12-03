// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What an item is for (FR-38), as the API names it, each knowing its word.
enum ItemType {
  /// Purchases only.
  purchases('categories.typePurchases'),

  /// Contractor payments only.
  contractorPayments('categories.typeContractorPayments'),

  /// Both purchases and contractor payments.
  both('categories.typeBoth'),

  /// Revenue: a unit sold, with its sales invoice.
  sale('categories.typeSale'),

  /// Revenue: VAT refunded, recorded like any other revenue (redix-api #96, D23).
  vatRefund('categories.typeVatRefund'),

  /// Revenue: anything else that comes in.
  otherRevenue('categories.typeOtherRevenue'),

  /// Revenue: what the partners put in, less what they took out; its tables are its partners, each a table as a contract is (redix-api #109).
  capital('categories.typeCapital');

  const ItemType(this.wordKey);

  /// The key of the word that names this type.
  final String wordKey;

  /// True for a revenue type: its entries are money coming in, on the revenue side of the summary (FR-38).
  bool get isRevenue => index >= sale.index;

  /// True for a type that takes purchases, which alone has sub-tables (the owner, 7 Nov 2026).
  bool get takesPurchases => this == purchases || this == both;

  /// True for a type that takes contracts, whose payments have a column set of their own (redix-api #193, R11).
  bool get takesContracts => this == contractorPayments || this == both;

  /// True for a type with tables besides its contracts', which have a column set.
  bool get hasTables => this != contractorPayments;
}

/// The column sets of an item: one for its tables and one for its contracts, each empty for an item that has none (redix-api #193, R11).
typedef ItemSets = ({String setId, String contractsSetId});

/// An item (البند) under a category, as the API answers it.
class Item {
  /// The item the API describes in [json].
  Item.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      type = ItemType.values.byName(json['type'] as String),
      isActive = json['isActive'] as bool,
      showsTablePercentages = json['showsTablePercentages'] as bool,
      sets = (setId: json['setId'] as String? ?? '', contractsSetId: json['contractsSetId'] as String? ?? '');

  /// No item, for a screen whose list is not read yet.
  Item.none() : id = '', name = '', type = ItemType.both, isActive = false, showsTablePercentages = false, sets = (setId: '', contractsSetId: '');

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

  /// The column sets it points at.
  final ItemSets sets;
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

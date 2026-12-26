// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../structure/category.dart';
import '../structure/item_table_kind.dart';
import '../structure/project_column.dart';
import '../words/words.dart';

/// One table an entry may go into (redix-app #84, redix-api #110, #193). The table says what the entry is: an expense item's takes a purchase, a contract's a contractor payment,
/// a revenue item's revenue, and a partner's table the partners' equity (redix-api #226). Every entry asks the same things; what a table adds is answered here and nowhere else.
class EntryTable {
  /// The table the API describes in [json], of the item [itemId] named [itemName] on [side], the built-in item [builtIn] or none.
  EntryTable.fromJson(Map<String, dynamic> json, {required this.itemId, required this.itemName, required this.side, required this.builtIn})
    : id = json['id'] as String,
      kind = ItemTableKind.values.byName(json['kind'] as String),
      name = json['name'] as String,
      columnKeys = (json['columnKeys'] as List<dynamic>).cast<String>(),
      requiredKeys = (json['requiredKeys'] as List<dynamic>).cast<String>();

  /// No table chosen yet.
  EntryTable.none() : id = '', kind = ItemTableKind.table, name = '', itemId = '', itemName = '', side = Side.expenses, builtIn = BuiltIn.none, columnKeys = const [], requiredKeys = const [];

  /// The table's id, a contract's own.
  final String id;

  /// What it is.
  final ItemTableKind kind;

  /// Its name, its item's while it has none, or its contract's.
  final String name;

  /// Its item.
  final String itemId;

  /// Its item's name, as it was typed.
  final String itemName;

  /// Its item's side, which says what its entries are.
  final Side side;

  /// Which built-in item its item is, or none.
  final BuiltIn builtIn;

  /// The keys of the project's columns it ticks, which an entry in it is asked, in their order, as the API says (FR-41, redix-api #196 R3).
  final List<String> columnKeys;

  /// The keys of those columns an entry in it must give, which the table says (redix-api #196 R8).
  final List<String> requiredKeys;

  /// Whether an entry in it is asked the column [key].
  bool asks(String key) => columnKeys.contains(key);

  /// Whether an entry in it must give [column].
  bool requires(ProjectColumn column) => requiredKeys.contains(column.key);

  /// What the field of [column] is called in an entry in it: the column's name, marked when the table requires it.
  String labelOf(ProjectColumn column) => requires(column) ? '${column.name} *' : column.name;

  /// True while none is chosen.
  bool get isNone => id.isEmpty;

  /// True on the expense side: its entry may be a deduction, and is paid from an account the signed-in user may pay from. Revenue and the partners' equity
  /// use any of the project's accounts (redix-api #110 D7, #226 G6).
  bool get isExpense => side == Side.expenses;

  /// True for a contract's payments, which show the contract's figures.
  bool get asksContract => kind == ItemTableKind.contract;

  /// What a field shows of it in [words]: the table, then its sheet, the item, in brackets, as Contractor A (دفعات العظم) (the owner, 7 Nov 2026), a built-in item by its word
  /// (redix-api #226 G2, findings row 659), as the web's tableLabel; one named as its item, its name alone (redix-api #193, R30).
  String labelIn(Words words) {
    final item = builtIn.nameIn(itemName, words);
    return name == item ? name : '$name ($item)';
  }

  /// True for the table named as its item, which shows as its item's row.
  bool get isNamedAfterItem => kind == ItemTableKind.table && name == itemName;
}

/// An item and the tables of it an expense may go into, in the order its sheet prints them.
class TableItem {
  /// The item the API describes in [json].
  TableItem.fromJson(Map<String, dynamic> json)
    : this._(json['id'] as String, json['name'] as String, json['tables'] as List<dynamic>, Side.values.byName(json['side'] as String), BuiltIn.values.byName(json['builtIn'] as String));

  TableItem._(this.id, this.name, List<dynamic> tables, Side side, this.builtIn)
    : tables = [for (final table in tables) EntryTable.fromJson(table as Map<String, dynamic>, itemId: id, itemName: name, side: side, builtIn: builtIn)];

  /// The item's id.
  final String id;

  /// The item's name, as it was typed.
  final String name;

  /// Which built-in item it is, or none.
  final BuiltIn builtIn;

  /// Its name in [words]: a built-in item's word, any other's as it was typed (redix-api #226 G2, findings row 659).
  String nameIn(Words words) => builtIn.nameIn(name, words);

  /// Its tables.
  final List<EntryTable> tables;
}

/// A category of the items an expense may go into.
class TableCategory {
  /// The line the API describes in [json].
  TableCategory.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      standsAlone = json['standsAlone'] as bool,
      items = [for (final item in json['items'] as List<dynamic>) TableItem.fromJson(item as Map<String, dynamic>)];

  /// The category's id, or that of the item standing alone.
  final String id;

  /// Its name.
  final String name;

  /// True for an item in no category, its one item, which shows with no heading over it (redix-api #193, R19).
  final bool standsAlone;

  /// Its items an entry may go into.
  final List<TableItem> items;
}

/// Every table an entry may go into, by category and item, as the API offers them to the signed-in user (AC-05.3, AC-38.1, redix-api #110).
class EntryTables extends ApiList<TableCategory> {
  /// The tables of the project [projectId], seen through [session].
  EntryTables(Session session, String projectId) : super(session, '/projects/$projectId/entry-tables', 'categories', TableCategory.fromJson);

  /// The table [id]; none when it is not on offer.
  EntryTable tableOf(String id) => all.expand((category) => category.items).expand((item) => item.tables).where((table) => table.id == id).firstOrNull ?? EntryTable.none();
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import '../structure/built_in.dart';
import '../structure/side.dart';
import '../structure/item_table_kind.dart';
import '../structure/project_column.dart';

/// The tables a report screen's «إضافة قيد» keeps Add entry to (redix-api #228, the owner 28 Dec 2026): its side's, its item's, or the one table it shows, carried in
/// Add entry's address as scope.side, scope.item and scope.table, as the web's is. A scope naming none keeps every table, as the home's «إضافة قيد» does. A side's keeps
/// no built-in item's: «المبيعات» has its own page, never الإيرادات's (redix-api #229 G7).
class EntryScope {
  /// The tables on the side in [sides], of the item [itemId], and the one [tableId]; each empty keeps any.
  const EntryScope({this.sides = const [], this.itemId = '', this.tableId = ''});

  /// The side it keeps; none for any.
  final List<Side> sides;

  /// The item it keeps; empty for any.
  final String itemId;

  /// The one table it keeps; empty for any.
  final String tableId;

  /// Whether it names nothing, and so keeps every table.
  bool get keepsEvery => sides.isEmpty && itemId.isEmpty && tableId.isEmpty;

  /// Whether it keeps [table]: its item's, and of them the one table it names; else its side's that no built-in item holds; as the web's entryScope does.
  bool holds(EntryTable table) => itemId.isEmpty
      ? sides.isEmpty || (sides.contains(table.side) && table.builtIn == BuiltIn.none)
      : table.itemId == itemId && (tableId.isEmpty || table.id == tableId);

  /// The scope as Add entry's address carries it.
  Map<String, String> get query => {'scope.side': sides.map((side) => side.name).join(), if (itemId.isNotEmpty) 'scope.item': itemId, if (tableId.isNotEmpty) 'scope.table': tableId};
}

/// One table an entry may go into (redix-app #84, redix-api #110, #193). The table says what the entry is: an expense item's takes a purchase, a contract's a contractor payment,
/// a revenue item's revenue, and a partner's table the partners' equity (redix-api #226). Every entry asks the same things; what a table adds is answered here and nowhere else.
class EntryTable {
  /// The table the API describes in [json], of the item [itemId] named [itemName] on [side], built in as [builtIn].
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

  /// Its item's name, as the API names it to the reader: a built-in item's by its word in their language (findings row 662).
  final String itemName;

  /// Its item's side, which says what its entries are.
  final Side side;

  /// Whether its item is one built into every project, and which (redix-api #226 G2, #229 G7).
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

  /// What a field shows of it: the table, then its sheet, the item, in brackets, as Contractor A (دفعات العظم) (the owner, 7 Nov 2026), as the web's tableLabel; one named
  /// as its item, its name alone (redix-api #193, R30).
  String get label => name == itemName ? name : '$name ($itemName)';

  /// True for the table named as its item, which shows as its item's row.
  bool get isNamedAfterItem => kind == ItemTableKind.table && name == itemName;
}

/// An item and the tables of it an expense may go into, in the order its sheet prints them.
class TableItem {
  /// The item the API describes in [json].
  TableItem.fromJson(Map<String, dynamic> json)
    : this._(json['id'] as String, json['name'] as String, json['tables'] as List<dynamic>, Side.values.byName(json['side'] as String), BuiltIn.values.byName(json['builtIn'] as String));

  TableItem._(this.id, this.name, List<dynamic> tables, Side side, BuiltIn builtIn)
    : tables = [for (final table in tables) EntryTable.fromJson(table as Map<String, dynamic>, itemId: id, itemName: name, side: side, builtIn: builtIn)];

  /// The item's id.
  final String id;

  /// The item's name, as the API names it to the reader: a built-in item's by its word in their language (findings row 662).
  final String name;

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
  EntryTable tableOf(String id) => firstOf((table) => table.id == id);

  /// The first table on offer that [holds] keeps, in the API's order; none when there is none: the table a report screen's «إضافة قيد» opens on (redix-api #228).
  EntryTable firstOf(bool Function(EntryTable table) holds) => all.expand((category) => category.items).expand((item) => item.tables).where(holds).firstOrNull ?? EntryTable.none();
}

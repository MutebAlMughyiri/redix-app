// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../contracts/contract.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project_column.dart';
import 'ticked_column.dart';
import 'typed_table.dart';

/// What a table of an item is, as the API names it.
enum ItemTableKind {
  /// A table with a name, or its item's.
  table,

  /// A contract's payments, named after its contractor.
  contract,
}

/// One table of an item (redix-api #193, R22), as the API answers it, with the project's columns it ticks (#196 R3).
class ItemTable {
  /// The table the API describes in [json].
  ItemTable.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = ItemTableKind.values.byName(json['kind'] as String),
      name = json['name'] as String,
      ticks = TickedColumn.listOf(json['columns'] as List<dynamic>),
      count = json['count'] as int,
      contract = json.containsKey('contract') ? Contract.fromJson(json['contract'] as Map<String, dynamic>) : Contract.none();

  /// No table, while none is chosen.
  ItemTable.none() : id = '', kind = ItemTableKind.table, name = '', ticks = const [], count = 0, contract = Contract.none();

  /// The table's id, a contract's own.
  final String id;

  /// What it is.
  final ItemTableKind kind;

  /// Its name, its item's while it has none, or the contractor's.
  final String name;

  /// The project's columns it ticks, each required or not.
  final List<TickedColumn> ticks;

  /// How many approved entries it holds.
  final int count;

  /// The contract it is; none for a table that is none.
  final Contract contract;

  /// What its row says under its name, in [words]: that it is a contract and what remains of it (R32), and how many approved entries it holds.
  String lineIn(Words words) => partsLine([
    if (contract.isOpenValue)
      words.contractsOpenValue
    else if (kind == ItemTableKind.contract) ...[words.tablesIsContract, '${words.contractsRemaining} ${formatMoney(contract.remaining)}'],
    words.reportsEntriesCount.fill(['$count']),
  ]);
}

/// An item's tables in the order its sheet prints them, and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class ItemTables extends ApiList<ItemTable> {
  /// The tables of the item [itemId] of the project [projectId], seen through [session].
  ItemTables(Session session, this.projectId, this.itemId) : super(session, '/projects/$projectId/items/$itemId/tables', 'categories', ItemTable.fromJson);

  /// The project.
  final String projectId;

  /// The item.
  final String itemId;

  String get _path => '/projects/$projectId/items/$itemId/tables';

  /// Moves the table at [from] to [to], which is its place in the item's sheet.
  Future<String> move(int from, int to) {
    final order = moved(all, from, to);
    return reorder('$_path/reorder', {'ids': [for (final table in order) table.id]}, order);
  }

  /// The project's columns a new table of the item ticks first: what the last table of an item of its side ticks (redix-api #196 G10, G11); none when that
  /// could not be read, the fixed ones being every table's.
  Future<List<TickedColumn>> newTicks() async => TickedColumn.listOf((await objectAt('$_path/new'))['columns'] as List<dynamic>? ?? const []);

  /// Adds the table [typed], ticking those of the project's [columns] it has, after the item's others.
  Future<String> add(TypedTable typed, List<ProjectColumn> columns) async => typed.refusal.isEmpty ? await change(_path, typed.bodyOf(columns)) : typed.refusal;

  /// Makes [table] what [typed] says, ticking those of the project's [columns] it has; it is not turned into a contract, or back, once an entry is in it (D30). A
  /// value column unticked leaves its entries, which its question said first (G1).
  Future<String> edit(ItemTable table, TypedTable typed, List<ProjectColumn> columns) async =>
      typed.refusal.isEmpty ? await put('$_path/${table.id}', typed.bodyOf(columns)) : typed.refusal;

  /// Removes [table], which the API refuses while entries are in it (G16).
  Future<String> delete(ItemTable table) => deleteAt('$_path/${table.id}');
}

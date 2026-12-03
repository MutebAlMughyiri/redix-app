// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../contracts/contract.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'typed_table.dart';

/// What a table of an item is, as the API names it.
enum ItemTableKind {
  /// A table with a name, or its item's.
  table,

  /// A contract's payments, named after its contractor.
  contract,
}

/// One table of an item (redix-api #193, R22), as the API answers it.
class ItemTable {
  /// The table the API describes in [json].
  ItemTable.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = ItemTableKind.values.byName(json['kind'] as String),
      name = json['name'] as String,
      setId = json['setId'] as String,
      count = json['count'] as int,
      contract = json.containsKey('contract') ? Contract.fromJson(json['contract'] as Map<String, dynamic>) : Contract.none();

  /// The table's id, a contract's own.
  final String id;

  /// What it is.
  final ItemTableKind kind;

  /// Its name, its item's while it has none, or the contractor's.
  final String name;

  /// Its column set.
  final String setId;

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

  /// Adds the table [typed], after the item's others.
  Future<String> add(TypedTable typed) async => typed.refusal.isEmpty ? await change(_path, typed.body) : typed.refusal;

  /// Makes [table] what [typed] says; it is not turned into a contract, or back, once an entry is in it (D30).
  Future<String> edit(ItemTable table, TypedTable typed) async => typed.refusal.isEmpty ? await put('$_path/${table.id}', typed.body) : typed.refusal;

  /// Removes [table], which the API refuses while entries are in it (G16).
  Future<String> delete(ItemTable table) => deleteAt('$_path/${table.id}');

  /// Gives [table] columns of its own: a copy of the set it uses (R23).
  Future<String> giveOwnColumns(ItemTable table) => change('$_path/${table.id}/own-columns', {});
}

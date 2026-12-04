// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'category.dart';
import 'named_list.dart';

/// A column set (مجموعة الأعمدة) of a project, as the API answers it: each table points at one (redix-api #193, R23).
class ColumnSet implements NamedRow {
  /// The set the API describes in [json].
  ColumnSet.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      columns = json['columns'] as int,
      tables = json['tables'] as int,
      forTables = {for (final type in json['forTables'] as List<dynamic>) ItemType.values.byName(type as String)},
      forContracts = json['forContracts'] as bool;

  @override
  final String id;

  @override
  final String name;

  /// How many columns it has, and how many tables use it.
  final int columns, tables;

  /// The types a new table of whose items is offered it first (D25).
  final Set<ItemType> forTables;

  /// True for the set a new contract's table is offered first (D25).
  final bool forContracts;

  @override
  String lineIn(Words words) => words.columnSetsCounts.fill(['$columns', '$tables']);
}

/// The column sets of a project.
class ColumnSets extends NamedList<ColumnSet> {
  /// The sets of the project [projectId], seen through [session].
  ColumnSets(Session session, String projectId) : super(session, '/projects/$projectId/column-sets', 'columnSets', ColumnSet.fromJson);

  /// The name of the set [id]; empty until the sets are read.
  String nameOf(String id) => all.where((set) => set.id == id).map((set) => set.name).join();

  /// How many tables use the set [id]; none until the sets are read.
  int tablesOf(String id) => all.where((set) => set.id == id).map((set) => set.tables).firstOrNull ?? 0;

  /// The set a new table of an item of [type] is offered first, a contract's when [isContract]: the one the newest of its kind uses, else the project's first (D25).
  String firstFor(ItemType type, {required bool isContract}) =>
      all.where((set) => isContract ? set.forContracts : set.forTables.contains(type)).followedBy(all).map((set) => set.id).firstOrNull ?? '';
}

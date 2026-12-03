// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'category.dart';
import 'named_list.dart';

/// A column set (مجموعة الأعمدة) of a project, as the API answers it: each item points at one for its tables and one for its contracts (redix-api #193, R11).
class ColumnSet implements NamedRow {
  /// The set the API describes in [json].
  ColumnSet.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      columns = json['columns'] as int,
      items = json['items'] as int,
      forTables = _typesOf(json['forTables']),
      forContracts = _typesOf(json['forContracts']);

  static Set<ItemType> _typesOf(Object? json) => {for (final type in json! as List<dynamic>) ItemType.values.byName(type as String)};

  @override
  final String id;

  @override
  final String name;

  /// How many columns it has, and how many items use it.
  final int columns, items;

  /// The types a new item of which is offered it first, for its tables and for its contracts (G11).
  final Set<ItemType> forTables, forContracts;

  @override
  String lineIn(Words words) => words.columnSetsCounts.fill(['$columns', '$items']);
}

/// The column sets of a project.
class ColumnSets extends NamedList<ColumnSet> {
  /// The sets of the project [projectId], seen through [session].
  ColumnSets(Session session, String projectId) : super(session, '/projects/$projectId/column-sets', 'columnSets', ColumnSet.fromJson);

  /// The name of the set [id]; empty until the sets are read.
  String nameOf(String id) => all.where((set) => set.id == id).map((set) => set.name).join();

  /// The sets a new item of [type] is offered first: those the newest item of its type uses, else the project's first (G11).
  ItemSets firstFor(ItemType type) => (setId: _first((set) => set.forTables.contains(type)), contractsSetId: _first((set) => set.forContracts.contains(type)));

  String _first(bool Function(ColumnSet set) isUsed) => all.where(isUsed).followedBy(all).map((set) => set.id).firstOrNull ?? '';
}

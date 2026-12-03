// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'set_column.dart';

/// The columns of one of a project's column sets (UC-013), and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class Columns extends ApiList<SetColumn> {
  /// The columns at the API [_path], seen through [session].
  Columns(Session session, this._path) : super(session, _path, 'columns', SetColumn.fromJson);

  final String _path;

  /// The API's address of the columns of the set [setId] of the project [projectId].
  static String pathOf(String projectId, String setId) => '/projects/$projectId/column-sets/$setId/columns';

  /// Whether a column of the set holds the fact [holds] already, which one of a set's columns does at most (redix-api #193, R8).
  bool holdFact(ColumnHolds holds) => !holds.isValue && all.any((column) => column.holds == holds);

  /// Adds a column named [name] at the end, holding [holds], of the list [listId] when it offers one. A name the naming rule refuses is refused here first (redix-api #107 R2).
  Future<String> add(String name, ColumnHolds holds, {required String listId, required bool isRequired, required bool showInReports}) async => isNamed(name)
      ? await change(_path, {'name': name, 'holds': holds.name, if (listId.isNotEmpty) 'listId': listId, 'isRequired': isRequired, 'showInReports': showInReports})
      : 'columns.invalidName';

  /// Changes [column]; what it holds never changes.
  Future<String> edit(SetColumn column, String name, {required bool isRequired, required bool showInReports}) async =>
      isNamed(name) ? await put('$_path/${column.id}', {'name': name, 'isRequired': isRequired, 'showInReports': showInReports}) : 'columns.invalidName';

  /// Deletes [column]: the values it keeps go, which History keeps, and a fact stays in its entries (redix-api #193, R7).
  Future<String> delete(SetColumn column) => deleteAt('$_path/${column.id}');

  /// How many tables and entries [column] is used by, which the question before deleting it names; [uncounted] of each when the API could not say.
  Future<({int tables, int entries})> useOf(SetColumn column) async {
    final use = await objectAt('$_path/${column.id}/use');
    return (tables: use['tables'] as int? ?? uncounted, entries: use['entries'] as int? ?? uncounted);
  }

  /// What [useOf] answers when the API could not say.
  static const uncounted = -1;

  /// Moves the column at [from] to [to].
  Future<String> move(int from, int to) {
    final order = moved(all, from, to);
    return reorder('$_path/reorder', {'ids': [for (final column in order) column.id]}, order);
  }
}

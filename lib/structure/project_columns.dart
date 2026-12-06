// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'project_column.dart';

/// The project's columns in their one order, which every table and Add entry follow (UC-013, redix-api #196 R2, D3), and the one way to change them. Each change
/// returns an empty string once made, otherwise the word key of the refusal.
class ProjectColumns extends ApiList<ProjectColumn> {
  /// The columns of the project [projectId], seen through [session].
  ProjectColumns(Session session, String projectId) : this._(session, '/projects/$projectId/columns');

  ProjectColumns._(Session session, this._path) : super(session, _path, 'columns', ProjectColumn.fromJson);

  final String _path;

  /// Whether the project has a column holding the fact [holds] already, which it holds at most one of (G4).
  bool holdsTaken(ColumnHolds holds) => !holds.isValue && all.any((column) => column.holds == holds);

  /// Adds a column named [name], holding [holds], printed in the reports when [showInReports], last of the project's; a list column with its [choices], in order
  /// (D4), one left empty not added. A name the naming rule refuses is refused here first (redix-api #107 R2).
  Future<String> add(String name, ColumnHolds holds, {required bool showInReports, List<String> choices = const []}) async {
    final named = [for (final choice in choices) if (choice.trim().isNotEmpty) choice];
    return [name, ...named].every(isNamed)
        ? await change(_path, {'name': name, 'holds': holds.name, 'showInReports': showInReports, if (named.isNotEmpty) 'choices': named})
        : _invalidName;
  }

  /// Names [column] [name], printed in the reports when [showInReports], and makes a list column's [choices] what they are typed, as the web's popup saves them
  /// (D4, D6): each held one named and offered as typed, each new one added last; one left empty is not added. The name reaches every table (G2). Stops at the
  /// first refusal.
  Future<String> edit(ProjectColumn column, String name, {required bool showInReports, List<TypedChoice> choices = const []}) async {
    final added = choices.where((choice) => choice.id.isEmpty && choice.name.trim().isNotEmpty);
    final changed = choices.where((choice) => column.choices.any((held) => held.id == choice.id && (held.name != choice.name || held.isOffered != choice.isOffered)));
    if (![name, for (final choice in [...changed, ...added]) choice.name].every(isNamed)) {
      return _invalidName;
    }
    var refusal = await put('$_path/${column.id}', {'name': name, 'showInReports': showInReports});
    for (final choice in changed) {
      refusal = refusal.isEmpty ? await put('$_path/${column.id}/choices/${choice.id}', {'name': choice.name, 'isOffered': choice.isOffered}) : refusal;
    }
    for (final choice in added) {
      refusal = refusal.isEmpty ? await change('$_path/${column.id}/choices', {'name': choice.name}) : refusal;
    }
    return refusal;
  }

  /// Removes [column] from every table: the values entries keep under it go, which History keeps, and a fact stays on its entries (G3, D2).
  Future<String> delete(ProjectColumn column) => deleteAt('$_path/${column.id}');

  /// How many tables tick [column] and how many entries hold it, of the table [tableId] alone when given, which the question before removing it names (G1, G3);
  /// [uncounted] of each when the API could not say.
  Future<({int tables, int entries})> useOf(ProjectColumn column, {String tableId = ''}) async {
    final use = await objectAt('$_path/${column.id}/use${tableId.isEmpty ? '' : '?tableId=$tableId'}');
    return (tables: use['tables'] as int? ?? uncounted, entries: use['entries'] as int? ?? uncounted);
  }

  /// What [useOf] answers when the API could not say.
  static const uncounted = -1;

  /// Moves the column at [from] to [to], the order of every table and of Add entry (D3).
  Future<String> move(int from, int to) {
    final order = moved(all, from, to);
    return reorder('$_path/reorder', {'ids': [for (final column in order) column.id]}, order);
  }

  /// Puts the choices of the list [column] in the order of [ids], as its dialog has them dragged (D4).
  Future<String> moveChoices(ProjectColumn column, List<String> ids) {
    final order = [for (final id in ids) ...column.choices.where((choice) => choice.id == id)];
    return reorder('$_path/${column.id}/choices/reorder', {'ids': ids}, [for (final each in all) each.id == column.id ? each.withChoices(order) : each]);
  }

  /// The word a name the naming rule refuses is refused with here, before it is sent, as the API refuses it (redix-api #107 R2).
  static const _invalidName = 'columns.invalidName';
}

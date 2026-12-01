// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'category.dart';
import 'item_column.dart';

/// The columns of one item, or of a project's default template for one type of item (UC-013), and the one way to change them. Both sit at the same shape of address; [applyToAll] means
/// something only to the template. Each change returns an empty string once made, otherwise the word key of the refusal.
class Columns extends ApiList<ItemColumn> {
  /// The columns at the API [_path], seen through [session].
  Columns(Session session, this._path) : super(session, _path, 'columns', ItemColumn.fromJson);

  final String _path;

  /// The API's address of the columns of the item [itemId] of the project [projectId].
  static String itemPath(String projectId, String itemId) => '/projects/$projectId/items/$itemId/columns';

  /// The API's address of the default template of the project [projectId] for [type].
  static String templatePath(String projectId, ItemType type) => '/projects/$projectId/default-columns/${type.name}';

  /// Adds a column at the end, with the [choices] of a list, named as typed, each giving no sign (redix-api #129). What the API's refusalOfNew would refuse is refused here
  /// first, in its order (redix-api #107 R2): a name the naming rule refuses, then a list with no choice once trimmed, or one the naming rule refuses.
  Future<String> add(String name, ColumnDataType dataType, {required bool isRequired, required bool showInReports, required List<String> choices, required bool applyToAll}) async {
    if (!isNamed(name)) {
      return 'columns.invalidName';
    }
    if (dataType == ColumnDataType.list && !_areChoices(choices)) {
      return 'columns.invalidOptions';
    }
    return change(_path, {
      'name': name,
      'dataType': dataType.name,
      'isRequired': isRequired,
      'showInReports': showInReports,
      'choices': [for (final choice in choices) {'name': choice}],
      'applyToAllItems': applyToAll,
    });
  }

  /// Changes [column], and adds [newChoices] to its choices, each giving no sign; its type never changes, and no choice is taken away. A name the naming rule refuses, then
  /// a new choice it refuses, is refused here first, as the API's edited refuses them (redix-api #107 R2).
  Future<String> edit(ItemColumn column, String name, {required bool isRequired, required bool showInReports, List<String> newChoices = const [], required bool applyToAll}) async {
    if (!isNamed(name)) {
      return 'columns.invalidName';
    }
    if (!_namedChoices(newChoices).every(isNamed)) {
      return 'columns.invalidOptions';
    }
    return put('$_path/${column.id}', {
      'name': name,
      'isRequired': isRequired,
      'showInReports': showInReports,
      if (newChoices.isNotEmpty) 'newChoices': [for (final choice in newChoices) {'name': choice}],
      'applyToAllItems': applyToAll,
    });
  }

  /// The choices of [typed] the API keeps, as its choicesOf takes them: each trimmed, none empty.
  static Iterable<String> _namedChoices(List<String> typed) => typed.map((choice) => choice.trim()).where((choice) => choice.isNotEmpty);

  /// Whether [typed] gives a list a choice at least, each one the naming rule takes, as the API's acceptable asks.
  static bool _areChoices(List<String> typed) => _namedChoices(typed).isNotEmpty && _namedChoices(typed).every(isNamed);

  /// Deletes [column] at once, its values with it, which History keeps (redix-api #111 R6, R13); with [applyToAll], a template's column goes from every item of its type.
  Future<String> delete(ItemColumn column, {required bool applyToAll}) => deleteAt('$_path/${column.id}?applyToAllItems=$applyToAll');

  /// How many entries hold a value of the item's [column], which the question before deleting it names (redix-api #111 R6); [uncounted] when the API could not say.
  Future<int> valuesCount(ItemColumn column) async => switch ((await objectAt('$_path/${column.id}/values-count'))['entries']) {
    final int count => count,
    _ => uncounted,
  };

  /// What [valuesCount] answers when the API could not say.
  static const uncounted = -1;

  /// Moves the column at [from] to [to].
  Future<String> move(int from, int to, {required bool applyToAll}) {
    final order = moved(all, from, to);
    return reorder('$_path/reorder', {'ids': [for (final column in order) column.id], 'applyToAllItems': applyToAll}, order);
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'category.dart';
import 'item_tables.dart';

/// The lines of a project's summary, its categories with their items and the items standing alone, expenses first (UC-012, redix-api #193, R19), and the one way to change
/// them. Each change returns an empty string once made, otherwise the word key of the refusal.
class Categories extends ApiList<Category> {
  /// The categories of the project [projectId], seen through [session].
  Categories(Session session, this.projectId) : super(session, '/projects/$projectId/categories', 'categories', Category.fromJson);

  /// The project these categories belong to.
  final String projectId;

  /// The item [id]; none while the list is not read yet.
  Item itemOf(String id) => all.expand((category) => category.items).firstWhere((item) => item.id == id, orElse: Item.none);

  /// The lines of a side, revenue when [isRevenue], in order.
  List<Category> ofSide({required bool isRevenue}) => all.where((line) => line.isRevenue == isRevenue).toList();

  /// The category the item [id] is in; empty for one standing alone.
  String categoryIdOf(String id) => all.where((line) => !line.standsAlone && line.items.any((item) => item.id == id)).map((line) => line.id).join();

  /// Adds a category named [name] at the end of its side, revenue when [isRevenue].
  Future<String> addCategory(String name, {required bool isRevenue}) async => isNamed(name) ? await change('/projects/$projectId/categories', {'name': name, 'isRevenue': isRevenue}) : _invalidName;

  /// Moves the line at [from] of its side, revenue when [isRevenue], to [to], which is its place in the periodic report.
  Future<String> moveLine(int from, int to, {required bool isRevenue}) {
    final order = moved(ofSide(isRevenue: isRevenue), from, to);
    final others = ofSide(isRevenue: !isRevenue);
    return reorder('/projects/$projectId/categories/reorder', {'ids': [for (final line in order) line.id]}, isRevenue ? [...others, ...order] : [...order, ...others]);
  }

  /// Names [category] [name].
  Future<String> renameCategory(Category category, String name) async => isNamed(name) ? await put('/projects/$projectId/categories/${category.id}', {'name': name}) : _invalidName;

  /// Takes [category] and its items out of entry; they stay in the reports.
  Future<String> disableCategory(Category category) => change('/projects/$projectId/categories/${category.id}/disable', {});

  /// Brings the disabled [category] back into entry.
  Future<String> enableCategory(Category category) => change('/projects/$projectId/categories/${category.id}/enable', {});

  /// Deletes [category], which holds no item.
  Future<String> deleteCategory(Category category) => deleteAt('/projects/$projectId/categories/${category.id}');

  /// Adds an item named [name] of [type], with no table yet, at the end of the category [categoryId], or standing alone at the end of its side when that is empty
  /// (redix-api #196 R1, R5).
  Future<String> addItem(String name, ItemType type, {required String categoryId}) async => isNamed(name)
      ? await change('/projects/$projectId/items', {'name': name, 'type': type.name, if (categoryId.isNotEmpty) 'categoryId': categoryId})
      : _invalidName;

  /// The names of the tables ticking the column [columnId], each with its item's but one named as its item, which Columns counts and its dialog names (redix-api #196 G2).
  List<String> tablesTicking(String columnId) => [
    for (final line in all)
      for (final item in line.items)
        for (final table in item.tables)
          if (table.hasColumn(columnId)) table.kind == ItemTableKind.table && table.name == item.name ? table.name : '${table.name} (${item.name})',
  ];

  /// Moves the item of [category] at [from] to [to], which is its place in the periodic report.
  Future<String> moveItem(Category category, int from, int to) {
    final items = moved(category.items, from, to);
    return reorder('/projects/$projectId/categories/${category.id}/items/reorder', {'ids': [for (final item in items) item.id]}, [
      for (final each in all) each.id == category.id ? each.withItems(items) : each,
    ]);
  }

  /// Names [item] [name].
  Future<String> renameItem(Item item, String name) async => isNamed(name) ? await put('/projects/$projectId/items/${item.id}', {'name': name}) : _invalidName;

  /// Takes [item] out of entry; it stays in the reports.
  Future<String> disableItem(Item item) => change('/projects/$projectId/items/${item.id}/disable', {});

  /// Brings the disabled [item] back into entry.
  Future<String> enableItem(Item item) => change('/projects/$projectId/items/${item.id}/enable', {});

  /// Sets whether [item]'s sheet in the report calculates each table's percentage of the grand total.
  Future<String> setTablePercentages(Item item, bool isOn) => put('/projects/$projectId/items/${item.id}/table-percentages', {'isOn': isOn});

  /// Moves [item] to the other side, revenue when [isRevenue], which the API refuses once something is recorded in it.
  Future<String> changeItemSide(Item item, {required bool isRevenue}) =>
      put('/projects/$projectId/items/${item.id}/side', {'type': (isRevenue ? ItemType.revenue : ItemType.expenses).name});

  /// Puts [item] in the category [categoryId], or stands it alone when that is empty (redix-api #193, R19).
  Future<String> moveItemTo(Item item, String categoryId) => put('/projects/$projectId/items/${item.id}/category', {if (categoryId.isNotEmpty) 'categoryId': categoryId});

  /// The word a name the naming rule refuses is refused with here, before it is sent, as the API refuses it (redix-api #107 R2).
  static const _invalidName = 'categories.invalidName';
}

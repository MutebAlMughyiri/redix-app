// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import 'category.dart';

/// The lines of a project's summary, its categories with their items and the items standing alone, expenses first (UC-012, redix-api #193, R19), read only:
/// the web sets them up (redix-app #126).
class Categories extends ApiList<Category> {
  /// The categories of the project [projectId], seen through [session].
  Categories(Session session, String projectId) : super(session, '/projects/$projectId/categories', 'categories', Category.fromJson);

  /// The lines of a side, revenue when [isRevenue], in order.
  List<Category> ofSide({required bool isRevenue}) => all.where((line) => line.isRevenue == isRevenue).toList();

  /// How many tables tick the column [columnId], which Columns shows (redix-api #196 G2).
  int tablesTicking(String columnId) => all.expand((line) => line.items).expand((item) => item.tables).where((table) => table.columnIds.contains(columnId)).length;
}

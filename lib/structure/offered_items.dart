// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import 'category.dart';
import 'side.dart';

/// What an entry of one side may choose from, by line: a category's items, or an item standing alone. The API owns what is on offer (AC-05.3, AC-38.1).
class OfferedItems extends ApiList<Category> {
  /// The items of the project [projectId] on offer on [side], seen through [session].
  OfferedItems(Session session, String projectId, Side side) : super(session, '/projects/$projectId/categories/offered?side=${side.name}', 'categories', Category.fromJson);
}

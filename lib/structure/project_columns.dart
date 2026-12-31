// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import 'project_column.dart';

/// The project's columns in their one order, which every table and Add entry follow (UC-013, redix-api #196 R2, D3), read only: the web sets them up
/// (redix-app #126).
class ProjectColumns extends ApiList<ProjectColumn> {
  /// The columns of the project [projectId], seen through [session].
  ProjectColumns(Session session, String projectId) : super(session, '/projects/$projectId/columns', 'columns', ProjectColumn.fromJson);
}

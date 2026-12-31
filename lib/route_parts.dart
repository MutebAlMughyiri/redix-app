// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import 'projects/project.dart';
import 'projects/projects.dart';

/// What a route's address carries, read the one way every feature's routes read it.
extension RouteParts on GoRouterState {
  /// The path's part named [key]; empty on a route that names none: the one place a route's absent part is decided (redix-api #156).
  String part(String key) => pathParameters[key] ?? '';

  /// The query's value named [key]; empty when the link carries none.
  String query(String key) => uri.queryParameters[key] ?? '';

  /// The project the route is about; empty on a route that names none.
  String get projectId => part('projectId');

  /// The project a route is about: the one it was opened with, or the one its address names in [projects] - [Project.none] for one not
  /// held - so a link to any address never finds a screen without its project (findings row 396).
  Project projectIn(Projects projects) => switch (extra) {
    final Project project => project,
    _ => projects.byId(projectId),
  };
}

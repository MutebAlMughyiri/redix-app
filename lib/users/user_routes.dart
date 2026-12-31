// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import '../join_requests/join_request_screen.dart';
import '../join_requests/join_requests_screen.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../route_parts.dart';
import 'my_permissions_screen.dart';
import 'new_user_screen.dart';
import 'permission_request_screen.dart';
import 'permission_requests_screen.dart';
import 'user_permissions_screen.dart';
import 'users_screen.dart';

/// The routes of a project's people: its users and their permissions, the signed-in user's own permissions and request, and the requests to join it.
class UserRoutes {
  /// The routes of the people of the projects in [projects], each project's owners in [cache].
  UserRoutes({required this._projects, required this._cache});

  final Projects _projects;
  final ProjectCache _cache;

  /// Every route of a project's people.
  List<GoRoute> get routes => [
    GoRoute(
      path: MyPermissionsScreen.path,
      builder: (context, state) => MyPermissionsScreen(
        project: state.projectIn(_projects),
        projects: _projects,
        tables: _cache.projectTablesOf(state.projectId),
        mine: _cache.myPermissionRequestOf(state.projectId),
      ),
    ),
    GoRoute(path: PermissionRequestScreen.path, builder: (context, state) => PermissionRequestScreen(project: state.projectIn(_projects), mine: _cache.myPermissionRequestOf(state.projectId))),
    GoRoute(path: PermissionRequestsScreen.path, builder: (context, state) => PermissionRequestsScreen(project: state.projectIn(_projects), requests: _cache.permissionRequestsOf(state.projectId))),
    GoRoute(path: JoinRequestsScreen.path, builder: (context, state) => JoinRequestsScreen(project: state.projectIn(_projects), joiners: _cache.joinersOf(state.projectId))),
    GoRoute(
      path: JoinRequestScreen.path,
      builder: (context, state) => JoinRequestScreen(
        project: state.projectIn(_projects),
        joiners: _cache.joinersOf(state.projectId),
        requestId: state.part('requestId'),
        tables: _cache.projectTablesOf(state.projectId),
      ),
    ),
    GoRoute(
      path: UsersScreen.path,
      builder: (context, state) => UsersScreen(users: _cache.usersOf(state.projectId), project: state.projectIn(_projects)),
    ),
    GoRoute(path: NewUserScreen.path, builder: (context, state) => NewUserScreen(project: state.projectIn(_projects), users: _cache.usersOf(state.projectId), tables: _cache.projectTablesOf(state.projectId)),
    ),
    GoRoute(
      path: UserPermissionsScreen.path,
      builder: (context, state) => UserPermissionsScreen(
        userId: state.part('userId'),
        users: _cache.usersOf(state.projectId),
        tables: _cache.projectTablesOf(state.projectId),
        project: state.projectIn(_projects),
      ),
    ),
  ];
}

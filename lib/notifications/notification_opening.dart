// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:go_router/go_router.dart';

import '../approvals/approvals_screen.dart';
import '../entries/entry_link_screen.dart';
import '../home/home_screen.dart';
import '../projects/projects.dart';
import '../projects/projects_screen.dart';
import '../projects/registered_projects_screen.dart';
import '../users/join_requests_screen.dart';
import '../users/my_permissions_screen.dart';
import '../users/permission_requests_screen.dart';
import 'notification_row.dart';
import 'notifications.dart';

/// The screen a notification of each kind opens in its project, a welcome or an approved entry removed, which is read no more, the project's
/// Home (redix-api #124 R3, the owner, 28 Dec 2026), and permissions a manager changed My permissions; any other kind opens its entry (UC-036,
/// redix-api #112 R6). A rejected join request names no project, so it opens the project list, where the request says why (redix-api #202 D4,
/// G6).
final _screens = <String, String Function(NotificationRow row)>{
  'entrySubmitted': (row) => ApprovalsScreen.pathOf(row.projectId),
  'permissionRequested': (row) => PermissionRequestsScreen.pathOf(row.projectId),
  'permissionRequestApproved': (row) => MyPermissionsScreen.pathOf(row.projectId),
  'permissionRequestRejected': (row) => MyPermissionsScreen.pathOf(row.projectId),
  'joinRequested': (row) => JoinRequestsScreen.pathOf(row.projectId),
  'joinRequestApproved': (row) => HomeScreen.pathOf(row.projectId),
  'addedToProject': (row) => HomeScreen.pathOf(row.projectId),
  'entryRemoved': (row) => HomeScreen.pathOf(row.projectId),
  'permissionsChanged': (row) => MyPermissionsScreen.pathOf(row.projectId),
};

/// The screen a notification about its project itself opens, outside any project: Registered projects for one registered, told to the admin
/// (UC-066, the owner, 28 Dec 2026); any other the project list.
const _outside = <String, String>{'projectRegistered': RegisteredProjectsScreen.path};

/// What a tap on a notification does, the same on its row in the bell and on its push (UC-036, redix-app #52 R3).
extension NotificationOpening on NotificationRow {
  /// Marks it seen among [notifications], and opens through [router] what it is about among [projects].
  void open(GoRouter router, Notifications notifications, Projects projects) {
    unawaited(notifications.markRead(this));
    final project = projects.byId(projectId);
    if (isAboutProject || project.isNone) {
      router.go(_outside[kind] ?? ProjectsScreen.path);
      return;
    }
    unawaited(router.push(_screens[kind]?.call(this) ?? EntryLinkScreen.pathOf(projectId, entryId), extra: project));
  }
}

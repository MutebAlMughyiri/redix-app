// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../approvals/approvals_screen.dart';
import '../entries/entry_link_screen.dart';
import '../home/home_screen.dart';
import '../projects/projects_screen.dart';
import '../projects/registered_projects_screen.dart';
import '../join_requests/join_requests_screen.dart';
import '../users/my_permissions_screen.dart';
import '../users/permission_requests_screen.dart';
import 'notification_row.dart';

/// What a notification tells (UC-036), as the API names it, in the API's order: each kind knows the screen it opens in its project, and
/// whether it is about its project itself, which opens none (the owner, 28 Dec 2026).
enum NotificationKind {
  /// An entry waits for approval: it opens Approvals.
  entrySubmitted(opens: _approvals),

  /// An entry was approved: it opens the entry.
  entryApproved,

  /// An entry was rejected: it opens the entry.
  entryRejected,

  /// The project was approved.
  projectApproved(isAboutProject: true),

  /// The project was rejected.
  projectRejected(isAboutProject: true),

  /// A permission was asked for: it opens the permission requests.
  permissionRequested(opens: _permissionRequests),

  /// An asked permission was given: it opens My permissions.
  permissionRequestApproved(opens: _myPermissions),

  /// An asked permission was refused: it opens My permissions.
  permissionRequestRejected(opens: _myPermissions),

  /// Someone asked to join: it opens the join requests.
  joinRequested(opens: _joinRequests),

  /// A request to join was approved: it opens the project's Home.
  joinRequestApproved(opens: _home),

  /// A request to join was rejected: it names no project, so it opens the project list, where the request says why (redix-api #202 D4, G6).
  joinRequestRejected,

  /// The person was added to the project, a welcome: it opens the project's Home (redix-api #124 R3).
  addedToProject(opens: _home),

  /// A project was registered, told to the admins: it opens Registered projects (UC-066).
  projectRegistered(
    isAboutProject: true,
    outside: RegisteredProjectsScreen.path,
  ),

  /// An approved entry was removed, read no more: it opens the project's Home.
  entryRemoved(opens: _home),

  /// A manager changed the person's permissions: it opens My permissions.
  permissionsChanged(opens: _myPermissions),

  /// The person was removed from the project, theirs no more (the owner, 28 Dec 2026).
  removedFromProject(isAboutProject: true);

  const NotificationKind({this.opens = _entry, this.isAboutProject = false, this.outside = ProjectsScreen.path});

  /// The screen a notification of this kind opens in its project.
  final String Function(NotificationRow row) opens;

  /// True when it opens no screen of its project: one about the project itself, or a removal from it.
  final bool isAboutProject;

  /// The screen it opens outside any project: when it is about its project, or its project is not the person's.
  final String outside;

  /// The key of the word saying it.
  String get wordKey => 'notifications.$name';

  /// The key of the word saying it about an entry, naming the entry's number.
  String get numberedWordKey => 'notifications.${name}Numbered';
}

String _entry(NotificationRow row) => EntryLinkScreen.pathOf(row.projectId, row.entryId);

String _approvals(NotificationRow row) => ApprovalsScreen.pathOf(row.projectId);

String _permissionRequests(NotificationRow row) => PermissionRequestsScreen.pathOf(row.projectId);

String _myPermissions(NotificationRow row) => MyPermissionsScreen.pathOf(row.projectId);

String _joinRequests(NotificationRow row) => JoinRequestsScreen.pathOf(row.projectId);

String _home(NotificationRow row) => HomeScreen.pathOf(row.projectId);

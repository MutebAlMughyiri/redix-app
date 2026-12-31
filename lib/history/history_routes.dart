// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import '../accounts/account_history_screen.dart';
import '../approvals/approval_history_screen.dart';
import '../auth/session.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../route_parts.dart';
import 'my_history.dart';
import 'my_history_screen.dart';
import 'project_history_screen.dart';

/// The routes of the histories: an account's, the approvals', the project's, and the signed-in user's own.
class HistoryRoutes {
  /// The routes of the histories of the projects in [projects], read as [session], each project's owners in [cache].
  HistoryRoutes({required this._session, required this._projects, required this._cache});

  final Session _session;
  final Projects _projects;
  final ProjectCache _cache;
  late final _myHistory = MyHistory(_session);

  /// Every history's route.
  List<GoRoute> get routes => [
    GoRoute(
      path: AccountHistoryScreen.path,
      builder: (context, state) => AccountHistoryScreen(
        project: state.projectIn(_projects),
        history: _cache.historyOf(state.projectId),
        accounts: _cache.accountsOf(state.projectId),
        members: _cache.membersOf(state.projectId),
      ),
    ),
    GoRoute(
      path: ApprovalHistoryScreen.path,
      builder: (context, state) => ApprovalHistoryScreen(project: state.projectIn(_projects), history: _cache.approvalHistoryOf(state.projectId), members: _cache.membersOf(state.projectId)),
    ),
    GoRoute(
      path: ProjectHistoryScreen.path,
      builder: (context, state) => ProjectHistoryScreen(project: state.projectIn(_projects), history: _cache.projectHistoryOf(state.projectId), members: _cache.membersOf(state.projectId)),
    ),
    GoRoute(path: MyHistoryScreen.path, builder: (context, state) => MyHistoryScreen(history: _myHistory, name: _session.mine.displayName, project: state.projectIn(_projects))),
  ];
}

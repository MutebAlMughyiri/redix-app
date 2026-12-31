// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../approvals/approvals_screen.dart';
import '../attachments/attachment_screen.dart';
import '../attachments/phone_files.dart';
import '../attachments/picked_file.dart';
import '../auth/session.dart';
import '../config/local_config.dart';
import '../home/home_screen.dart';
import '../notifications/notifications.dart';
import '../offline/outbox.dart';
import '../offline/project_sync.dart';
import '../offline/waiting_screen.dart';
import '../projects/project.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../route_parts.dart';
import '../structure/side.dart';
import 'add_entry_screen.dart';
import 'entries_screen.dart';
import 'entry_link_screen.dart';
import 'entry_tables.dart';
import 'opened_entry.dart';

/// The routes of a project's entries: the home with Add entry under it, the entries, an entry's link, a kept file, what waits to be sent, and the approvals.
class EntryRoutes {
  /// The routes of the entries of the projects in [projects], recorded as [session] with this phone's choices in [localConfig], each project's owners in
  /// [cache], what waits to be sent in [outbox], the notifications in [notifications], the phone's files through [capture], and a file shared from
  /// another app in [shared].
  EntryRoutes({required this._session, required this._localConfig, required this._capture, required this._projects, required this._notifications, required this._outbox, required this._cache, required this._shared});

  final Session _session;
  final LocalConfig _localConfig;
  final PhoneFiles _capture;
  final Projects _projects;
  final Notifications _notifications;
  final Outbox _outbox;
  final ProjectCache _cache;
  final PickedFile Function() _shared;
  late final _sync = ProjectSync(_session);

  /// Every entry route, the home first.
  List<GoRoute> get routes => [
    _home,
    GoRoute(
      path: ApprovalsScreen.path,
      builder: (context, state) => ApprovalsScreen(project: state.projectIn(_projects), approvals: _cache.approvalsOf(state.projectId), focusEntryId: state.query('entry')),
    ),
    GoRoute(
      path: EntryLinkScreen.path,
      builder: (context, state) => EntryLinkScreen(projectId: state.projectId, entryId: state.part('entryId'), projects: _projects, openedOf: _cache.openedEntryOf),
    ),
    GoRoute(
      path: AttachmentScreen.path,
      builder: (context, state) => AttachmentScreen(
        projectId: state.projectId,
        attachmentId: state.part('attachmentId'),
        fileName: state.query('name'),
        contentType: state.extra as String? ?? '',
        session: _session,
        capture: _capture,
      ),
    ),
    GoRoute(path: WaitingScreen.path, builder: (context, state) => WaitingScreen(projectId: state.projectId, outbox: _outbox)),
    GoRoute(
      path: EntriesScreen.path,
      builder: (context, state) => EntriesScreen(
        project: state.projectIn(_projects),
        entries: _cache.searchedEntriesOf(state.projectId),
        session: _session,
        startsSearching: state.uri.queryParameters.containsKey('search'),
      ),
    ),
  ];

  /// The project's home, with Add entry under it.
  GoRoute get _home => GoRoute(
    path: HomeScreen.path,
    // Keyed by its project: go_router keeps a page by its pattern, so Switch project would otherwise keep the last project's home, read for it (the owner, 31 Dec 2026).
    builder: (context, state) => HomeScreen(
      key: ValueKey(state.projectId),
      projectId: state.projectId,
      projects: _projects,
      accounts: _cache.offeredAccountsOf(state.projectId),
      outbox: _outbox,
      sync: _sync,
      entries: _cache.newestEntriesOf(state.projectId),
      notifications: _notifications,
      summary: _cache.summaryOf(state.projectId),
      waiting: _cache.waitingOf(state.projectId),
      localConfig: _localConfig,
      session: _session,
    ),
    routes: [
      GoRoute(
        path: AddEntryScreen.path,
        builder: (context, state) => _addEntryScreen(state.projectId, state.projectIn(_projects), state),
      ),
    ],
  );

  /// Add entry for the project [projectId] names, [project], as the route's query asks it: a shared file, an entry to change or read, or the scope it opened in.
  AddEntryScreen _addEntryScreen(String projectId, Project project, GoRouterState state) => AddEntryScreen(
    readAgain: () => Future.wait([_cache.searchedEntriesOf(projectId).load(), _cache.summaryOf(projectId).load(), _cache.waitingOf(projectId).load(), _cache.offeredAccountsOf(projectId).load()]),
    sharedFile: state.uri.queryParameters.containsKey('shared') ? _shared() : PickedFile.none(),
    editingId: state.query('entry'),
    isReading: state.uri.queryParameters.containsKey('read'),
    rejectionReason: state.query('reason'),
    scope: EntryScope(sides: [...Side.values.where((side) => side.name == state.query('scope.side'))], itemId: state.query('scope.item'), tableId: state.query('scope.table')),
    project: project,
    recording: _cache.recordingOf(projectId),
    tables: _cache.entryTablesOf(projectId),
    contracts: _cache.contractStandingsOf(projectId),
    accounts: _cache.offeredAccountsOf(projectId),
    paymentMethods: _cache.offeredPaymentMethodsOf(projectId),
    suppliers: _cache.suppliersOf(projectId),
    columns: _cache.columnsOf(projectId),
    attachments: _cache.attachmentsOf(projectId),
    capture: _capture,
    openEntry: () => OpenedEntry(_session, projectId),
    restore: _cache.newestEntriesOf(projectId).restore,
    approvals: _cache.approvalsOf(projectId),
    revenueAccounts: _cache.revenueAccountsOf(projectId),
  );
}

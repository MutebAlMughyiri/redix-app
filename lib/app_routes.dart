// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'projects/project_cache.dart';
import 'attachments/phone_files.dart';
import 'attachments/picked_file.dart';
import 'auth/google_signed_in_screen.dart';
import 'auth/session.dart';
import 'auth/sign_in.dart';
import 'auth/sign_in_code_screen.dart';
import 'auth/sign_in_screen.dart';
import 'config/network_inspector.dart';
import 'home/home_screen.dart';
import 'entries/add_entry_screen.dart';
import 'notifications/notifications.dart';
import 'notifications/notifications_screen.dart';
import 'offline/outbox.dart';
import 'reports/summary_side.dart';
import 'reports/report_files.dart';
import 'join_requests/join_requests.dart';
import 'projects/refused_screen.dart';
import 'auth/permission.dart';
import 'projects/screen_needs.dart';
import 'projects/projects.dart';
import 'projects/projects_screen.dart';
import 'sharing/share_screen.dart';
import 'words/app_language.dart';
import 'config/app_config.dart';
import 'config/local_config.dart';
import 'entries/entry_link_screen.dart';
import 'update/update_screen.dart';
import 'launcher/launcher_add_entry.dart';
import 'accounts/account_routes.dart';
import 'contracts/contract_routes.dart';
import 'entries/entry_routes.dart';
import 'history/history_routes.dart';
import 'projects/project_routes.dart';
import 'reports/report_routes.dart';
import 'route_parts.dart';
import 'users/user_routes.dart';

/// Where the app goes: every screen's route and what each is built from, and where an address leads instead - the update screen, sign-in, the share screen with
/// a file shared before signing in, or the page saying why a project's screen cannot open (redix-app #86 D3, #129 R1, redix-api #208 R9, #230 B3).
class AppRoutes {
  /// The routes of the app signed in through [session], shown in [language], keeping this phone's choices in [localConfig], reaching the phone's files through
  /// [capture], listing [projects] and [notifications], keeping what waits to be sent in [outbox], and each project's owners in [cache].
  AppRoutes({
    required this._session,
    required this._language,
    required this._localConfig,
    required this._capture,
    required this._projects,
    required this._notifications,
    required this._outbox,
    required this._cache,
  });

  final Session _session;
  final AppLanguage _language;
  final LocalConfig _localConfig;
  final PhoneFiles _capture;
  final Projects _projects;
  final Notifications _notifications;
  final Outbox _outbox;
  final ProjectCache _cache;

  var _shared = PickedFile.none();

  /// A shared entry's link opened before signing in, to open once signed in (redix-app #83, R8); empty for none.
  var _afterSignIn = '';

  late final _signIn = SignIn(_session);
  late final _joinRequests = JoinRequests(_session);
  late final _reportFiles = ReportFiles(_session, _capture);

  /// The router the app goes through, beginning where [_landing] says.
  late final router = GoRouter(
    navigatorKey: inspectorNavigatorKey,
    initialLocation: _landing,
    refreshListenable: Listenable.merge([_session.access, config.mustUpdateTurns]),
    redirect: (context, state) => _redirect(state.matchedLocation) ?? _refusal(state),
    routes: [
      GoRoute(path: ProjectsScreen.path, builder: (context, state) => ProjectsScreen(projects: _projects, joins: _joinRequests, session: _session, notifications: _notifications)),
      GoRoute(path: NotificationsScreen.path, builder: (context, state) => NotificationsScreen(notifications: _notifications, projects: _projects)),
      GoRoute(
        path: ShareScreen.path,
        builder: (context, state) => ShareScreen(
          file: _shared,
          projects: _projects,
          entriesOf: _cache.shareEntriesOf,
          attachmentsOf: _cache.attachmentsOf,
          onDone: _letGoOfShared,
        ),
      ),
      GoRoute(path: UpdateScreen.path, builder: (context, state) => const UpdateScreen()),
      GoRoute(path: SignInScreen.path, builder: (context, state) => SignInScreen(session: _session, signIn: _signIn, language: _language, localConfig: _localConfig)),
      GoRoute(
        path: SignInCodeScreen.path,
        redirect: (context, state) => state.extra is String ? null : SignInScreen.path,
        builder: (context, state) => SignInCodeScreen(signIn: _signIn, login: state.extra! as String, localConfig: _localConfig),
      ),
      GoRoute(path: GoogleSignedInScreen.path, builder: (context, state) => GoogleSignedInScreen(signIn: _signIn, link: state.uri, localConfig: _localConfig)),
      GoRoute(path: LauncherAddEntry.path, redirect: (context, state) => _addEntryLanding()),
      ...ProjectRoutes(session: _session, language: _language, localConfig: _localConfig, capture: _capture, projects: _projects, cache: _cache, reportFiles: _reportFiles, joinRequests: _joinRequests).routes,
      ...UserRoutes(projects: _projects, cache: _cache).routes,
      ...EntryRoutes(session: _session, localConfig: _localConfig, capture: _capture, projects: _projects, notifications: _notifications, outbox: _outbox, cache: _cache, shared: () => _shared).routes,
      ...AccountRoutes(projects: _projects, cache: _cache).routes,
      ...ContractRoutes(capture: _capture, projects: _projects, cache: _cache, reportFiles: _reportFiles).routes,
      ...HistoryRoutes(session: _session, projects: _projects, cache: _cache).routes,
      ...ReportRoutes(session: _session, projects: _projects, cache: _cache, reportFiles: _reportFiles).routes,
    ],
  );

  /// Where the session lands at app start and at sign-in, and nowhere else, so Switch project is never bounced (AC-37.1): the default project's home, or the project list.
  String get _landing => _session.mine.defaultProjectId.isEmpty ? ProjectsScreen.path : HomeScreen.pathOf(_session.mine.defaultProjectId);

  /// Where «إضافة قيد» from outside the app lands, the icon's menu and the home-screen widget alike (redix-app #86, the rule, D3), once the projects are read, so a start from
  /// the launcher knows whether the person may still open the default project and record in it: Add entry in it when they may record there, its home when not, where the
  /// button is gray (R6, AC-59.6), and the project list when they may open no default project (R3, AC-59.3). Signed out, the router opens sign-in first (AC-59.5).
  Future<String> _addEntryLanding() async {
    await _projects.load();
    final project = _projects.byId(_session.mine.defaultProjectId);
    if (!project.mayOpen) {
      return ProjectsScreen.path;
    }
    return HomeScreen.mayEnterEntries(project) ? AddEntryScreen.pathOf(project.id) : HomeScreen.pathOf(project.id);
  }

  /// The permissions a project's screen at [state] asks, as [screenNeeds] says.
  static List<Permission> _needsOf(GoRouterState state) => screenNeeds(
    state.fullPath ?? '',
    isEditing: state.uri.queryParameters.containsKey('entry'),
    side: SummarySide.values.firstWhere((side) => side.name == state.part('side'), orElse: () => SummarySide.expenses),
  );

  /// Where a project's screen opened without what it asks goes instead: the page saying why (redix-api #208 R9, D15). Nowhere while the project is not read yet,
  /// whose screen the API then refuses as it reads it.
  String? _refusal(GoRouterState state) {
    final needs = _needsOf(state);
    final project = _projects.byId(state.projectId);
    return needs.isEmpty || project.isNone || needs.any(project.may) ? null : RefusedScreen.pathOf(project.id, needs.first);
  }

  /// Where [location] leads: the update screen alone while this build is below the API's minimum, and away from it once it is not (redix-app #129 R1, R7); then
  /// sign-in while the session is closed, and on from sign-in once it opens.
  String? _redirect(String location) {
    final onUpdate = location == UpdateScreen.path;
    if (config.mustUpdate) {
      return onUpdate ? null : UpdateScreen.path;
    }
    final session = _session;
    if (onUpdate) {
      return _landing;
    }
    if (!session.isOpen) {
      if (location == SignInScreen.path || location == SignInCodeScreen.path || location == GoogleSignedInScreen.path) {
        return null;
      }
      _afterSignIn = location;
      return SignInScreen.path;
    }
    if (location != SignInScreen.path && location != SignInCodeScreen.path) {
      return null;
    }
    final asked = _afterSignIn;
    _afterSignIn = '';
    return _shared.isNone ? (EntryLinkScreen.isLink(asked) ? asked : _landing) : ShareScreen.path;
  }

  /// Opens the share screen with [file], shared from another app (UC-038, AC-49.1); nothing for none.
  void openShared(PickedFile file) {
    if (!file.isNone) {
      _shared = file;
      router.go(ShareScreen.path);
    }
  }

  void _letGoOfShared() {
    _shared = PickedFile.none();
    router.go(_landing);
  }

  /// Lets go of the router.
  void dispose() => router.dispose();
}

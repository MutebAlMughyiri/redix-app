// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'documents/documents_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'accounts/accounts_screen.dart';
import 'accounts/reconcile_screen.dart';
import 'projects/project_cache.dart';
import 'attachments/phone_files.dart';
import 'attachments/picked_file.dart';
import 'auth/google_signed_in_screen.dart';
import 'auth/session.dart';
import 'auth/sign_in.dart';
import 'auth/sign_in_code_screen.dart';
import 'auth/sign_in_screen.dart';
import 'config/network_inspector.dart';
import 'contracts/contracts_screen.dart';
import 'home/home_screen.dart';
import 'history/my_history.dart';
import 'history/my_history_screen.dart';
import 'history/project_history_screen.dart';
import 'approvals/approvals_screen.dart';
import 'approvals/approval_history_screen.dart';
import 'attachments/attachment_screen.dart';
import 'entries/add_entry_screen.dart';
import 'entries/entries_screen.dart';
import 'entries/entry_tables.dart';
import 'entries/opened_entry.dart';
import 'notifications/notifications.dart';
import 'notifications/notifications_screen.dart';
import 'offline/outbox.dart';
import 'offline/project_sync.dart';
import 'offline/waiting_screen.dart';
import 'reports/summary_side.dart';
import 'reports/item_report.dart';
import 'reports/item_report_screen.dart';
import 'reports/item_reports_screen.dart';
import 'reports/periodic_report_screen.dart';
import 'reports/periodic_reports.dart';
import 'reports/report_files.dart';
import 'reports/reports_screen.dart';
import 'reports/vat_statement.dart';
import 'reports/vat_statement_screen.dart';
import 'join_requests/join_project_screen.dart';
import 'join_requests/join_requests.dart';
import 'projects/new_project_screen.dart';
import 'projects/refused_screen.dart';
import 'auth/permission.dart';
import 'project_files/project_file_refusal.dart';
import 'project_files/project_file_refusals_screen.dart';
import 'projects/project_info_screen.dart';
import 'projects/screen_needs.dart';
import 'projects/projects.dart';
import 'projects/projects_screen.dart';
import 'projects/registered_projects.dart';
import 'projects/time_zones.dart';
import 'projects/registered_projects_screen.dart';
import 'projects/project.dart';
import 'settings/email_choices.dart';
import 'payment_methods/payment_methods_screen.dart';
import 'settings/shared_settings_screen.dart';
import 'sharing/share_screen.dart';
import 'structure/side.dart';
import 'suppliers/suppliers_screen.dart';
import 'users/new_user_screen.dart';
import 'users/user_permissions_screen.dart';
import 'users/users_screen.dart';
import 'words/app_language.dart';
import 'config/app_config.dart';
import 'config/local_config.dart';
import 'entries/entry_link_screen.dart';
import 'update/update_screen.dart';
import 'accounts/account_history_screen.dart';
import 'users/my_permissions_screen.dart';
import 'users/permission_request_screen.dart';
import 'join_requests/join_request_screen.dart';
import 'join_requests/join_requests_screen.dart';
import 'users/permission_requests_screen.dart';
import 'launcher/launcher_add_entry.dart';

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
  late final _timeZones = TimeZones(_session);
  late final _sync = ProjectSync(_session);
  late final _registered = RegisteredProjects(_session);
  late final _emailChoices = EmailChoices(_session);
  late final _myHistory = MyHistory(_session);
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
      GoRoute(
        path: SharedSettingsScreen.path,
        builder: (context, state) => SharedSettingsScreen(
          session: _session,
          projects: _projects,
          project: _projectOf(state),
          language: _language,
          localConfig: _localConfig,
          emailChoices: _emailChoices,
        ),
      ),
      GoRoute(path: ProjectInfoScreen.path, builder: (context, state) => ProjectInfoScreen(project: _projectOf(state), projects: _projects, timeZones: _timeZones, capture: _capture, files: _reportFiles)),
      GoRoute(
        path: MyPermissionsScreen.path,
        builder: (context, state) => MyPermissionsScreen(
          project: _projectOf(state),
          projects: _projects,
          tables: _cache.projectTablesOf(state.projectId),
          mine: _cache.myPermissionRequestOf(state.projectId),
        ),
      ),
      GoRoute(path: PermissionRequestScreen.path, builder: (context, state) => PermissionRequestScreen(project: _projectOf(state), mine: _cache.myPermissionRequestOf(state.projectId))),
      GoRoute(path: PermissionRequestsScreen.path, builder: (context, state) => PermissionRequestsScreen(project: _projectOf(state), requests: _cache.permissionRequestsOf(state.projectId))),
      GoRoute(path: JoinRequestsScreen.path, builder: (context, state) => JoinRequestsScreen(project: _projectOf(state), joiners: _cache.joinersOf(state.projectId))),
      GoRoute(
        path: JoinRequestScreen.path,
        builder: (context, state) => JoinRequestScreen(
          project: _projectOf(state),
          joiners: _cache.joinersOf(state.projectId),
          requestId: state.part('requestId'),
          tables: _cache.projectTablesOf(state.projectId),
        ),
      ),
      GoRoute(path: NewProjectScreen.path, builder: (context, state) => NewProjectScreen(projects: _projects)),
      GoRoute(path: JoinProjectScreen.path, builder: (context, state) => JoinProjectScreen(joins: _joinRequests)),
      GoRoute(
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
            builder: (context, state) => _addEntryScreen(state.projectId, _projectOf(state), state),
          ),
        ],
      ),
      GoRoute(path: LauncherAddEntry.path, redirect: (context, state) => _addEntryLanding()),
      GoRoute(
        path: ProjectFileRefusalsScreen.path,
        builder: (context, state) => ProjectFileRefusalsScreen(
          projectName: _projects.byId(state.projectId).name,
          refusals: switch (state.extra) {
            final List<ProjectFileRefusal> refusals => refusals,
            _ => const [],
          },
        ),
      ),
      GoRoute(
        path: ApprovalsScreen.path,
        builder: (context, state) => ApprovalsScreen(project: _projectOf(state), approvals: _cache.approvalsOf(state.projectId), focusEntryId: state.query('entry')),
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
        path: RefusedScreen.path,
        builder: (context, state) => RefusedScreen(project: _projectOf(state), permission: Permission.named([state.part('permission')]).firstOrNull ?? Permission.readProject),
      ),
      GoRoute(path: RegisteredProjectsScreen.path, builder: (context, state) => RegisteredProjectsScreen(projects: _registered)),
      GoRoute(
        path: UsersScreen.path,
        builder: (context, state) => UsersScreen(users: _cache.usersOf(state.projectId), project: _projectOf(state)),
      ),
      GoRoute(path: NewUserScreen.path, builder: (context, state) => NewUserScreen(project: _projectOf(state), users: _cache.usersOf(state.projectId), tables: _cache.projectTablesOf(state.projectId)),
      ),
      GoRoute(
        path: UserPermissionsScreen.path,
        builder: (context, state) => UserPermissionsScreen(
          userId: state.part('userId'),
          users: _cache.usersOf(state.projectId),
          tables: _cache.projectTablesOf(state.projectId),
          project: _projectOf(state),
        ),
      ),
      GoRoute(
        path: PaymentMethodsScreen.path,
        builder: (context, state) => PaymentMethodsScreen(project: _projectOf(state), paymentMethods: _cache.paymentMethodsOf(state.projectId), accounts: _cache.accountsOf(state.projectId)),
      ),
      GoRoute(
        path: AccountsScreen.path,
        builder: (context, state) => AccountsScreen(
          project: _projectOf(state),
          accounts: _cache.accountsOf(state.projectId),
          reconciliations: _cache.reconciliationsOf(state.projectId),
          members: _cache.membersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: AccountHistoryScreen.path,
        builder: (context, state) => AccountHistoryScreen(
          project: _projectOf(state),
          history: _cache.historyOf(state.projectId),
          accounts: _cache.accountsOf(state.projectId),
          members: _cache.membersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ApprovalHistoryScreen.path,
        builder: (context, state) => ApprovalHistoryScreen(project: _projectOf(state), history: _cache.approvalHistoryOf(state.projectId), members: _cache.membersOf(state.projectId)),
      ),
      GoRoute(
        path: ProjectHistoryScreen.path,
        builder: (context, state) => ProjectHistoryScreen(project: _projectOf(state), history: _cache.projectHistoryOf(state.projectId), members: _cache.membersOf(state.projectId)),
      ),
      GoRoute(path: MyHistoryScreen.path, builder: (context, state) => MyHistoryScreen(history: _myHistory, name: _session.mine.displayName, project: _projectOf(state))),
      GoRoute(
        path: ReportsScreen.path,
        builder: (context, state) => ReportsScreen(
          project: _projectOf(state),
          periodicReports: _cache.periodicReportsOf(state.projectId),
          nextReport: _cache.nextReportOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ItemReportsScreen.path,
        builder: (context, state) => ItemReportsScreen(
          project: _projectOf(state),
          summary: _cache.summaryOf(state.projectId),
          side: SummarySide.values.firstWhere((side) => side.name == state.part('side'), orElse: () => SummarySide.expenses),
          tables: _cache.entryTablesOf(state.projectId),
        ),
      ),
      GoRoute(
        path: PeriodicReportScreen.path,
        builder: (context, state) => PeriodicReportScreen(
          project: _projectOf(state),
          openReport: () => PeriodicReport(_session, state.projectId, int.tryParse(state.part('number')) ?? 0),
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: ItemReportScreen.path,
        builder: _itemReportScreen,
      ),
      GoRoute(
        path: ItemReportScreen.contractPath,
        builder: _itemReportScreen,
      ),
      GoRoute(
        path: VatStatementScreen.path,
        builder: (context, state) => VatStatementScreen(
          project: _projectOf(state),
          openStatement: () => VatStatement(_session, state.projectId),
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: ReconcileScreen.path,
        builder: (context, state) => ReconcileScreen(project: _projectOf(state), reconciliations: _cache.reconciliationsOf(state.projectId)),
      ),
      GoRoute(
        path: DocumentsScreen.path,
        builder: (context, state) => DocumentsScreen(
          project: _projectOf(state),
          documents: _cache.documentsOf(state.projectId),
          capture: _capture,
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: SuppliersScreen.path,
        builder: (context, state) => SuppliersScreen(
          project: _projectOf(state),
          suppliers: _cache.suppliersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ContractsScreen.path,
        builder: (context, state) => ContractsScreen(
          project: _projectOf(state),
          contracts: _cache.contractsOf(state.projectId),
          items: _cache.expenseItemsOf(state.projectId),
          attachments: _cache.attachmentsOf(state.projectId),
          capture: _capture,
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: EntriesScreen.path,
        builder: (context, state) => EntriesScreen(
          project: _projectOf(state),
          entries: _cache.searchedEntriesOf(state.projectId),
          session: _session,
          startsSearching: state.uri.queryParameters.containsKey('search'),
        ),
      ),
    ],
  );

  AddEntryScreen _addEntryScreen(String projectId, Project project, GoRouterState state) => AddEntryScreen(
    readAgain: () => Future.wait([_cache.searchedEntriesOf(projectId).load(), _cache.summaryOf(projectId).load(), _cache.waitingOf(projectId).load(), _cache.offeredAccountsOf(projectId).load()]),
    sharedFile: state.uri.queryParameters.containsKey('shared') ? _shared : PickedFile.none(),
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

  /// The report at the route's own address, an item's or one contract's, whose API address is the same (the owner, 12 Nov 2026).
  ItemReportScreen _itemReportScreen(BuildContext context, GoRouterState state) => ItemReportScreen(
    project: _projectOf(state),
    address: state.uri.path,
    openReport: () => ItemReport(_session, state.uri.path),
    files: _reportFiles,
    tables: _cache.entryTablesOf(state.projectId),
    contractId: state.part('contractId'),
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

  /// The project a route is about: the one it was opened with, or the one its address names in the project list - [Project.none] for one not
  /// held - so a link to any address never finds a screen without its project (findings row 396).
  Project _projectOf(GoRouterState state) => switch (state.extra) {
    final Project project => project,
    _ => _projects.byId(state.projectId),
  };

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

extension on GoRouterState {
  /// The path's part named [key]; empty on a route that names none: the one place a route's absent part is decided (redix-api #156).
  String part(String key) => pathParameters[key] ?? '';

  /// The query's value named [key]; empty when the link carries none.
  String query(String key) => uri.queryParameters[key] ?? '';

  /// The project the route is about; empty on a route that names none.
  String get projectId => part('projectId');
}

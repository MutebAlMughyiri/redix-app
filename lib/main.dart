// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'documents/documents.dart';
import 'documents/documents_screen.dart';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import 'accounts/accounts.dart';
import 'accounts/accounts_screen.dart';
import 'accounts/offered_accounts.dart';
import 'accounts/reconcile_screen.dart';
import 'accounts/reconciliation.dart';
import 'api.dart';
import 'attachments/attachments.dart';
import 'attachments/invoice_capture.dart';
import 'attachments/picked_file.dart';
import 'auth/session.dart';
import 'auth/email_code_screen.dart';
import 'auth/google_signed_in_screen.dart';
import 'auth/sign_in_screen.dart';
import 'config/network_inspector.dart';
import 'contracts/contracts.dart';
import 'contracts/contracts_screen.dart';
import 'home/home_screen.dart';
import 'partners/capital.dart';
import 'partners/capital_movements.dart';
import 'partners/movements_screen.dart';
import 'partners/partners.dart';
import 'partners/partners_screen.dart';
import 'history/my_history.dart';
import 'history/my_history_screen.dart';
import 'history/project_history.dart';
import 'history/project_history_screen.dart';
import 'partners/partner_history.dart';
import 'partners/partner_history_screen.dart';
import 'approvals/approvals.dart';
import 'approvals/approvals_screen.dart';
import 'approvals/approval_history.dart';
import 'approvals/approval_history_screen.dart';
import 'attachments/attachment_screen.dart';
import 'entries/entry_recording.dart';
import 'entries/add_entry_screen.dart';
import 'entries/entries_screen.dart';
import 'entries/entry_tables.dart';
import 'entries/newest_entries.dart';
import 'entries/opened_entry.dart';
import 'notifications/notifications.dart';
import 'notifications/notifications_screen.dart';
import 'offline/outbox.dart';
import 'offline/project_sync.dart';
import 'offline/waiting_screen.dart';
import 'projects/members.dart';
import 'reports/summary.dart';
import 'reports/item_report.dart';
import 'reports/item_report_screen.dart';
import 'reports/item_reports_screen.dart';
import 'reports/periodic_report_screen.dart';
import 'reports/periodic_reports.dart';
import 'reports/report_files.dart';
import 'reports/reports_screen.dart';
import 'reports/vat_statement_screen.dart';
import 'projects/new_project_screen.dart';
import 'projects/project_file_refusal.dart';
import 'projects/project_file_refusals_screen.dart';
import 'projects/project_info_screen.dart';
import 'projects/projects.dart';
import 'projects/projects_screen.dart';
import 'projects/registered_projects.dart';
import 'projects/time_zones.dart';
import 'projects/registered_projects_screen.dart';
import 'projects/project.dart';
import 'settings/payment_methods.dart';
import 'settings/payment_methods_screen.dart';
import 'settings/shared_settings_screen.dart';
import 'sharing/share_screen.dart';
import 'structure/categories.dart';
import 'structure/categories_screen.dart';
import 'structure/category.dart';
import 'structure/column_sets.dart';
import 'structure/columns.dart';
import 'structure/item_tables.dart';
import 'structure/item_tables_screen.dart';
import 'structure/list_choices_screen.dart';
import 'structure/named_list_screen.dart';
import 'structure/offered_items.dart';
import 'structure/project_lists.dart';
import 'structure/set_columns_screen.dart';
import 'suppliers/suppliers.dart';
import 'suppliers/suppliers_screen.dart';
import 'users/new_user_screen.dart';
import 'users/table_ticks.dart';
import 'users/user_permissions_screen.dart';
import 'users/users.dart';
import 'users/users_screen.dart';
import 'words/app_language.dart';
import 'words/no_words_screen.dart';
import 'words/words.dart';
import 'config/app_config.dart';
import 'config/local_config.dart';
import 'entries/entry_link_screen.dart';
import 'ui/app_theme.dart';
import 'accounts/account_history.dart';
import 'accounts/account_history_screen.dart';
import 'users/my_permissions_screen.dart';
import 'users/permission_request_screen.dart';
import 'users/permission_requests.dart';
import 'users/permission_requests_screen.dart';
import 'entries/searched_entries.dart';
import 'launcher/launcher_add_entry.dart';

/// Starts the app with every call through [callsClient], which keeps each in Netoscope in a build whose config file turns
/// `NETWORK_INSPECTOR` on (qa's).
Future<void> main() => http.runWithClient(_start, callsClient);

/// Starts the app with the session and the language kept from an earlier start, if any. An app built without its environment's config
/// file stops here, rather than calling an address nobody chose.
Future<void> _start() async {
  if (apiBaseUrl.isEmpty) {
    throw StateError('No API address: build with --dart-define-from-file=config/<environment>.json, which sets API_BASE_URL.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  // A release build writes nothing to the device's log, where any app with the log's access could read which call failed and why (MASVS
  // STORAGE-2, redix-api findings row 431); debug and profile builds keep it for whoever builds the app.
  if (kReleaseMode) {
    debugPrint = (message, {wrapWidth}) {};
  }
  final session = Session();
  final language = AppLanguage();
  final localConfig = LocalConfig();
  await config.restore();
  unawaited(config.refresh());
  await session.restore();
  await language.restore();
  await localConfig.restore();
  runApp(RedixApp(session: session, language: language, localConfig: localConfig));
}

/// The app: its theme, its languages, and its screens. Without a session every screen leads to sign-in.
class RedixApp extends StatefulWidget {
  /// The app, signed in through [session], shown in [language], keeping this phone's choices in [localConfig], and reaching the phone's camera and files through [capture].
  const RedixApp({super.key, required this.session, required this.language, required this.localConfig, this.capture = const InvoiceCapture()});

  /// The signed-in session the screens depend on.
  final Session session;

  /// The language the user chose; the phone's while none is chosen.
  final AppLanguage language;

  /// What this phone keeps of its own choices.
  final LocalConfig localConfig;

  /// The phone's camera and files.
  final InvoiceCapture capture;

  @override
  State<RedixApp> createState() => _RedixAppState();
}

class _RedixAppState extends State<RedixApp> {
  var _wordsAttempt = 0;
  var _shared = PickedFile.none();

  /// A shared entry's link opened before signing in, to open once signed in (redix-app #83, R8); empty for none.
  var _afterSignIn = '';
  late final StreamSubscription<PickedFile> _sharing;

  /// Renews the session each time the app comes back to the screen, so it learns soon what changed while it was away (redix-api #126 R6).
  late final AppLifecycleListener _lifecycle;
  late final _projects = Projects(widget.session);
  late final _timeZones = TimeZones(widget.session);
  late final _outbox = Outbox(widget.session, widget.session.store);
  late final _sync = ProjectSync(widget.session);
  late final _registered = RegisteredProjects(widget.session);
  late final _notifications = Notifications(widget.session);
  late final _usersOf = _kept((projectId) => Users(widget.session, projectId));
  late final _permissionRequestsOf = _kept((projectId) => PermissionRequests(widget.session, projectId));
  late final _myPermissionRequestOf = _kept((projectId) => MyPermissionRequest(widget.session, projectId));
  late final _categoriesOf = _kept((projectId) => Categories(widget.session, projectId));
  late final _columnSetsOf = _kept((projectId) => ColumnSets(widget.session, projectId));
  late final _listsOf = _kept((projectId) => ProjectLists(widget.session, projectId));
  late final _paymentMethodsOf = _kept((projectId) => PaymentMethods(widget.session, projectId));
  late final _accountsOf = _kept((projectId) => Accounts(widget.session, projectId));
  late final _reconciliationsOf = _kept((projectId) => Reconciliations(widget.session, projectId));
  late final _historyOf = _kept((projectId) => AccountHistory(widget.session, projectId));
  late final _partnerHistoryOf = _kept((projectId) => PartnerHistory(widget.session, projectId));
  late final _approvalHistoryOf = _kept((projectId) => ApprovalHistory(widget.session, projectId));
  late final _projectHistoryOf = _kept((projectId) => ProjectHistory(widget.session, projectId));
  late final _myHistory = MyHistory(widget.session);
  late final _summaryOf = _kept((projectId) => Summary(widget.session, projectId));
  late final _capitalOf = _kept((projectId) => Capital(widget.session, projectId));
  late final _membersOf = _kept((projectId) => Members(widget.session, projectId));
  late final _partnersOf = _kept((projectId) => Partners(widget.session, projectId));
  late final _projectTablesOf = _kept((projectId) => ProjectTables(widget.session, projectId));
  late final _suppliersOf = _kept((projectId) => Suppliers(widget.session, projectId));
  late final _contractsOf = _kept((projectId) => Contracts(widget.session, projectId));
  late final _attachmentsOf = _kept((projectId) => Attachments(widget.session, projectId));
  late final _recordingOf = _kept((projectId) => EntryRecording(widget.session, projectId, _outbox));
  late final _newestEntriesOf = _kept((projectId) => NewestEntries(widget.session, projectId, widget.localConfig));
  late final _searchedEntriesOf = _kept((projectId) => SearchedEntries(widget.session, projectId, widget.localConfig));
  late final _shareEntriesOf = _kept((projectId) => SearchedEntries(widget.session, projectId, widget.localConfig, attachable: true));
  late final _openedEntryOf = _kept((projectId) => OpenedEntry(widget.session, projectId));
  late final _approvalsOf = _kept((projectId) => Approvals(widget.session, projectId));
  late final _offeredAccountsOf = _kept((projectId) => OfferedAccounts(widget.session, projectId));
  late final _columnsAt = _kept((path) => Columns(widget.session, path));
  late final _periodicReportsOf = _kept((projectId) => PeriodicReports(widget.session, projectId));
  late final _nextReportOf = _kept((projectId) => NextReport(widget.session, projectId));
  late final _documentsOf = _kept((projectId) => Documents(widget.session, projectId));
  late final _entryTablesOf = _kept((projectId) => EntryTables(widget.session, projectId));
  late final _itemReportAt = _kept((path) => ItemReport(widget.session, path));
  final _offeredItemLists = <String, OfferedItems>{};
  final _periodicReports = <String, PeriodicReport>{};
  final _partnerMovements = <String, CapitalMovements>{};
  final _itemTables = <String, ItemTables>{};
  late final _reportFiles = ReportFiles(widget.session, widget.capture);

  late final _router = GoRouter(
    navigatorKey: inspectorNavigatorKey,
    initialLocation: HomeScreen.landingOf(widget.session),
    refreshListenable: widget.session.access,
    redirect: (context, state) => _redirect(state.matchedLocation),
    routes: [
      GoRoute(path: ProjectsScreen.path, builder: (context, state) => ProjectsScreen(projects: _projects, session: widget.session, notifications: _notifications)),
      GoRoute(path: NotificationsScreen.path, builder: (context, state) => NotificationsScreen(notifications: _notifications, projects: _projects)),
      GoRoute(
        path: ShareScreen.path,
        builder: (context, state) => ShareScreen(
          file: _shared,
          projects: _projects,
          entriesOf: _shareEntriesOf,
          attachmentsOf: _attachmentsOf,
          onDone: _letGoOfShared,
        ),
      ),
      GoRoute(path: SignInScreen.path, builder: (context, state) => SignInScreen(session: widget.session, language: widget.language, localConfig: widget.localConfig)),
      GoRoute(
        path: EmailCodeScreen.path,
        redirect: (context, state) => state.extra is String ? null : SignInScreen.path,
        builder: (context, state) => EmailCodeScreen(session: widget.session, login: state.extra! as String, localConfig: widget.localConfig),
      ),
      GoRoute(path: GoogleSignedInScreen.path, builder: (context, state) => GoogleSignedInScreen(session: widget.session, link: state.uri, localConfig: widget.localConfig)),
      GoRoute(
        path: SharedSettingsScreen.path,
        builder: (context, state) => SharedSettingsScreen(
          session: widget.session,
          projects: _projects,
          project: _projectOf(state),
          language: widget.language,
          localConfig: widget.localConfig,
        ),
      ),
      GoRoute(path: ProjectInfoScreen.path, builder: (context, state) => ProjectInfoScreen(project: _projectOf(state), projects: _projects, timeZones: _timeZones)),
      GoRoute(
        path: MyPermissionsScreen.path,
        builder: (context, state) => MyPermissionsScreen(
          project: _projectOf(state),
          projects: _projects,
          tables: _projectTablesOf(state.projectId),
          mine: _myPermissionRequestOf(state.projectId),
        ),
      ),
      GoRoute(path: PermissionRequestScreen.path, builder: (context, state) => PermissionRequestScreen(project: _projectOf(state), mine: _myPermissionRequestOf(state.projectId))),
      GoRoute(path: PermissionRequestsScreen.path, builder: (context, state) => PermissionRequestsScreen(project: _projectOf(state), requests: _permissionRequestsOf(state.projectId))),
      GoRoute(path: NewProjectScreen.path, builder: (context, state) => NewProjectScreen(projects: _projects)),
      GoRoute(
        path: HomeScreen.path,
        builder: (context, state) => HomeScreen(
          projectId: state.projectId,
          projects: _projects,
          accounts: _accountsOf(state.projectId),
          outbox: _outbox,
          sync: _sync,
          entries: _newestEntriesOf(state.projectId),
          notifications: _notifications,
          summary: _summaryOf(state.projectId),
          localConfig: widget.localConfig,
          capture: widget.capture,
          files: _reportFiles,
        ),
        routes: [
          GoRoute(
            path: AddEntryScreen.path,
            builder: (context, state) => _addEntryScreen(
              state.projectId,
              _projectOf(state),
              state.uri.queryParameters,
            ),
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
        builder: (context, state) => ApprovalsScreen(project: _projectOf(state), approvals: _approvalsOf(state.projectId), focusEntryId: state.uri.queryParameters['entry'] ?? ''),
      ),
      GoRoute(
        path: EntryLinkScreen.path,
        builder: (context, state) => EntryLinkScreen(projectId: state.projectId, entryId: state.pathParameters['entryId'] ?? '', projects: _projects, openedOf: _openedEntryOf),
      ),
      GoRoute(
        path: AttachmentScreen.path,
        builder: (context, state) => AttachmentScreen(
          projectId: state.projectId,
          attachmentId: state.pathParameters['attachmentId'] ?? '',
          fileName: state.uri.queryParameters['name'] ?? '',
          contentType: state.extra as String? ?? '',
          session: widget.session,
          capture: widget.capture,
        ),
      ),
      GoRoute(path: WaitingScreen.path, builder: (context, state) => WaitingScreen(projectId: state.projectId, outbox: _outbox)),
      GoRoute(path: RegisteredProjectsScreen.path, builder: (context, state) => RegisteredProjectsScreen(projects: _registered)),
      GoRoute(
        path: UsersScreen.path,
        builder: (context, state) => UsersScreen(users: _usersOf(state.projectId), project: _projectOf(state)),
      ),
      GoRoute(path: NewUserScreen.path, builder: (context, state) => NewUserScreen(users: _usersOf(state.projectId), tables: _projectTablesOf(state.projectId)),
      ),
      GoRoute(
        path: UserPermissionsScreen.path,
        builder: (context, state) => UserPermissionsScreen(
          userId: state.pathParameters['userId'] ?? '',
          users: _usersOf(state.projectId),
          partners: _partnersOf(state.projectId),
          tables: _projectTablesOf(state.projectId),
          projectName: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: CategoriesScreen.path,
        builder: (context, state) => CategoriesScreen(categories: _categoriesOf(state.projectId), sets: _columnSetsOf(state.projectId), project: _projectOf(state)),
      ),
      GoRoute(
        path: NamedListScreen.columnSetsPath,
        builder: (context, state) => NamedListScreen(project: _projectOf(state), rows: _columnSetsOf(state.projectId), openPathOf: (set) => SetColumnsScreen.pathOf(state.projectId, set.id)),
      ),
      GoRoute(path: SetColumnsScreen.path, builder: (context, state) => _setColumnsScreen(state.projectId, state.pathParameters['setId'] ?? '', _projectOf(state))),
      GoRoute(
        path: NamedListScreen.listsPath,
        builder: (context, state) => NamedListScreen(project: _projectOf(state), rows: _listsOf(state.projectId), openPathOf: (list) => ListChoicesScreen.pathOf(state.projectId, list.id)),
      ),
      GoRoute(
        path: ListChoicesScreen.path,
        builder: (context, state) => ListChoicesScreen(project: _projectOf(state), listId: state.pathParameters['listId'] ?? '', lists: _listsOf(state.projectId)),
      ),
      GoRoute(
        path: PaymentMethodsScreen.path,
        builder: (context, state) => PaymentMethodsScreen(project: _projectOf(state), paymentMethods: _paymentMethodsOf(state.projectId), accounts: _accountsOf(state.projectId)),
      ),
      GoRoute(
        path: AccountsScreen.path,
        builder: (context, state) => AccountsScreen(
          project: _projectOf(state),
          accounts: _accountsOf(state.projectId),
          reconciliations: _reconciliationsOf(state.projectId),
          members: _membersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: AccountHistoryScreen.path,
        builder: (context, state) => AccountHistoryScreen(
          project: _projectOf(state),
          history: _historyOf(state.projectId),
          accounts: _accountsOf(state.projectId),
          members: _membersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ApprovalHistoryScreen.path,
        builder: (context, state) => ApprovalHistoryScreen(project: _projectOf(state), history: _approvalHistoryOf(state.projectId), members: _membersOf(state.projectId)),
      ),
      GoRoute(
        path: PartnerHistoryScreen.path,
        builder: (context, state) => PartnerHistoryScreen(
          project: _projectOf(state),
          history: _partnerHistoryOf(state.projectId),
          partners: _partnersOf(state.projectId),
          members: _membersOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ProjectHistoryScreen.path,
        builder: (context, state) => ProjectHistoryScreen(project: _projectOf(state), history: _projectHistoryOf(state.projectId), members: _membersOf(state.projectId)),
      ),
      GoRoute(path: MyHistoryScreen.path, builder: (context, state) => MyHistoryScreen(history: _myHistory, name: widget.session.displayName, project: _projectOf(state))),
      GoRoute(
        path: ReportsScreen.path,
        builder: (context, state) => ReportsScreen(
          project: _projectOf(state),
          periodicReports: _periodicReportsOf(state.projectId),
          nextReport: _nextReportOf(state.projectId),
        ),
      ),
      GoRoute(
        path: ItemReportsScreen.path,
        builder: (context, state) => ItemReportsScreen(
          project: _projectOf(state),
          summary: _summaryOf(state.projectId),
          side: SummarySide.values.firstWhere((side) => side.name == state.pathParameters['side'], orElse: () => SummarySide.expenses),
        ),
      ),
      GoRoute(
        path: PeriodicReportScreen.path,
        builder: (context, state) => PeriodicReportScreen(
          project: _projectOf(state),
          report: _periodicReports.putIfAbsent(state.uri.path, () => PeriodicReport(widget.session, state.projectId, int.tryParse(state.pathParameters['number'] ?? '') ?? 0)),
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
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: ReconcileScreen.path,
        builder: (context, state) => ReconcileScreen(project: _projectOf(state), reconciliations: _reconciliationsOf(state.projectId)),
      ),
      GoRoute(
        path: PartnersScreen.path,
        builder: (context, state) => PartnersScreen(
          project: _projectOf(state),
          partners: _partnersOf(state.projectId),
          members: _membersOf(state.projectId),
          capital: _capitalOf(state.projectId),
        ),
      ),
      GoRoute(
        path: MovementsScreen.path,
        builder: (context, state) => MovementsScreen(
          project: _projectOf(state),
          partnerName: state.uri.queryParameters['name'] ?? '',
          movements: _partnerMovements.putIfAbsent(state.uri.path, () => CapitalMovements(widget.session, state.projectId, state.pathParameters['partnerId'] ?? '')),
          capital: _capitalOf(state.projectId),
        ),
      ),
      GoRoute(
        path: DocumentsScreen.path,
        builder: (context, state) => DocumentsScreen(
          project: _projectOf(state),
          documents: _documentsOf(state.projectId),
          capture: widget.capture,
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: SuppliersScreen.path,
        builder: (context, state) => SuppliersScreen(
          project: _projectOf(state),
          suppliers: _suppliersOf(state.projectId),
          items: _offeredItemsOf(state.projectId, ItemType.purchases),
        ),
      ),
      GoRoute(
        path: ContractsScreen.path,
        builder: (context, state) => ContractsScreen(
          project: _projectOf(state),
          contracts: _contractsOf(state.projectId),
          suppliers: _suppliersOf(state.projectId),
          items: _offeredItemsOf(state.projectId, ItemType.contractorPayments),
          attachments: _attachmentsOf(state.projectId),
          capture: widget.capture,
          files: _reportFiles,
        ),
      ),
      GoRoute(
        path: EntriesScreen.path,
        builder: (context, state) => EntriesScreen(project: _projectOf(state), entries: _searchedEntriesOf(state.projectId), startsSearching: state.uri.queryParameters.containsKey('search')),
      ),
      GoRoute(
        path: ItemTablesScreen.path,
        builder: (context, state) => ItemTablesScreen(
          itemId: state.pathParameters['itemId'] ?? '',
          project: _projectOf(state),
          categories: _categoriesOf(state.projectId),
          tables: _itemTables.putIfAbsent(state.uri.path, () => ItemTables(widget.session, state.projectId, state.pathParameters['itemId'] ?? '')),
        ),
      ),
    ],
  );

  /// The items of [projectId] offered for [type]: an expense of that type, revenue of any kind, or a partner's capital item.
  OfferedItems _offeredItemsOf(String projectId, ItemType type) => _offeredItemLists.putIfAbsent('$projectId/${type.name}', () => OfferedItems(widget.session, projectId, type));

  AddEntryScreen _addEntryScreen(String projectId, Project project, Map<String, String> query) => AddEntryScreen(
    readAgain: () => Future.wait([_newestEntriesOf(projectId).load(), _searchedEntriesOf(projectId).load(), _summaryOf(projectId).load(), _accountsOf(projectId).load()]),
    sharedFile: query.containsKey('shared') ? _shared : PickedFile.none(),
    editingId: query['entry'] ?? '',
    isReading: query.containsKey('read'),
    rejectionReason: query['reason'] ?? '',
    project: project,
    recording: _recordingOf(projectId),
    tables: _entryTablesOf(projectId),
    contracts: _contractsOf(projectId),
    accounts: _offeredAccountsOf(projectId),
    paymentMethods: _paymentMethodsOf(projectId),
    suppliers: _suppliersOf(projectId),
    columnsOf: (setId) => _columnsAt(Columns.pathOf(projectId, setId)),
    attachments: _attachmentsOf(projectId),
    capture: widget.capture,
    opened: _openedEntryOf(projectId),
    approvals: _approvalsOf(projectId),
    projectAccounts: _accountsOf(projectId),
  );

  /// The report at the route's own address, an item's or one contract's, whose API address is the same (the owner, 12 Nov 2026).
  ItemReportScreen _itemReportScreen(BuildContext context, GoRouterState state) => ItemReportScreen(
    project: _projectOf(state),
    address: state.uri.path,
    report: _itemReportAt(state.uri.path),
    files: _reportFiles,
  );

  SetColumnsScreen _setColumnsScreen(String projectId, String setId, Project project) => SetColumnsScreen(
    project: project,
    setId: setId,
    sets: _columnSetsOf(projectId),
    columns: _columnsAt(Columns.pathOf(projectId, setId)),
    lists: _listsOf(projectId),
  );

  /// Where «إضافة قيد» from the icon or the widget lands (redix-app #86, the rule), once the projects are read, so a start from the launcher knows whether the person may still
  /// open the default project and record in it.
  Future<String> _addEntryLanding() async {
    await _projects.load();
    return HomeScreen.addEntryLandingOf(widget.session, _projects);
  }

  /// The project a route is about: the one it was opened with, or the one its address names in the project list - [Project.none] for one not
  /// held - so a link to any address never finds a screen without its project (findings row 396).
  Project _projectOf(GoRouterState state) => switch (state.extra) {
    final Project project => project,
    _ => _projects.byId(state.projectId),
  };

  String? _redirect(String location) {
    final session = widget.session;
    if (!session.isOpen) {
      if (location == SignInScreen.path || location == EmailCodeScreen.path || location == GoogleSignedInScreen.path) {
        return null;
      }
      _afterSignIn = location;
      return SignInScreen.path;
    }
    if (location != SignInScreen.path && location != EmailCodeScreen.path) {
      return null;
    }
    final asked = _afterSignIn;
    _afterSignIn = '';
    return _shared.isNone ? (EntryLinkScreen.isLink(asked) ? asked : HomeScreen.landingOf(session)) : ShareScreen.path;
  }

  void _openShared(PickedFile file) {
    if (!file.isNone) {
      _shared = file;
      _router.go(ShareScreen.path);
    }
  }

  void _letGoOfShared() {
    _shared = PickedFile.none();
    _router.go(HomeScreen.landingOf(widget.session));
  }

  @override
  void initState() {
    super.initState();
    unawaited(_outbox.start());
    _sharing = widget.capture.shared().listen(_openShared);
    _lifecycle = AppLifecycleListener(onResume: widget.session.renew);
    unawaited(LauncherAddEntry.listen(_router.go));
    widget.session.access.addListener(_forgetEntriesOnceClosed);
  }

  /// Empties the home-screen widget's rows however the session ends, signed out or refused (redix-app #86 R10).
  void _forgetEntriesOnceClosed() {
    if (!widget.session.isOpen) {
      unawaited(LauncherAddEntry.forgetEntries());
    }
  }

  @override
  void dispose() {
    unawaited(_sharing.cancel());
    widget.session.access.removeListener(_forgetEntriesOnceClosed);
    _lifecycle.dispose();
    _router.dispose();
    _outbox.dispose();
    super.dispose();
  }

  /// Loads the words again: the no-network screen's retry, and newer words fetched in the background (findings row 133).
  void _reloadWords() {
    if (mounted) {
      setState(() => _wordsAttempt++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.language, widget.localConfig]),
      builder: (context, _) => MaterialApp.router(
        routerConfig: _router,
        locale: widget.language.locale,
        onGenerateTitle: (context) => Words.of(context).appTitle,
        localizationsDelegates: [
          WordsDelegate(_wordsAttempt, onRefreshed: _reloadWords, onLoaded: LauncherAddEntry.showWords),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [for (final language in Words.languages) Locale(language)],
        theme: appThemeOf(Brightness.light),
        darkTheme: appThemeOf(Brightness.dark),
        themeMode: widget.localConfig.themeMode,
        builder: (context, child) => withInspectorButton(
          Words.of(context).isEmpty ? NoWordsScreen(onRetry: _reloadWords) : child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// What [make] builds for a key, a project's id or a route, built the first time it is asked for and then kept.
T Function(String) _kept<T>(T Function(String key) make) {
  final built = <String, T>{};
  return (key) => built.putIfAbsent(key, () => make(key));
}

extension on GoRouterState {
  /// The project the route is about; empty on a route that names none.
  String get projectId => pathParameters['projectId'] ?? '';
}

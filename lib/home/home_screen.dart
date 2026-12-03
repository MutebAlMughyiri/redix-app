// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../accounts/accounts.dart';
import '../attachments/invoice_capture.dart';
import '../accounts/custody_card.dart';
import '../auth/session.dart';
import '../approvals/approvals_screen.dart';
import '../entries/add_entry_screen.dart';
import '../entries/latest_entries.dart';
import '../entries/newest_entries.dart';
import '../notifications/notifications.dart';
import '../notifications/notifications_bell.dart';
import '../offline/outbox.dart';
import '../offline/project_sync.dart';
import '../offline/waiting_screen.dart';
import '../reports/report_files.dart';
import '../reports/summary.dart';
import 'summary_card.dart';
import '../projects/project.dart';
import '../projects/project_archive.dart';
import '../projects/project_file_loading.dart';
import '../projects/project_settings_card.dart';
import '../projects/projects.dart';
import '../projects/projects_screen.dart';
import '../settings/shared_settings_screen.dart';
import '../ui/api_list_body.dart';
import '../ui/bottom_button.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import '../config/local_config.dart';
import '../launcher/launcher_add_entry.dart';

/// The home of the open project (UC-010): the project, with what the user's permissions allow in it (AC-36.2). Each later use case adds to it.
class HomeScreen extends StatefulWidget {
  /// The home of the project [projectId], one of [projects], with [accounts], its accounts, reaching the phone's files through [capture] and taking files through [files].
  const HomeScreen({
    super.key,
    required this.projectId,
    required this.projects,
    required this.accounts,
    required this.outbox,
    required this.sync,
    required this.entries,
    required this.notifications,
    required this.summary,
    required this.localConfig,
    required this.capture,
    required this.files,
  });

  /// The phone's files, which a project file and an archive are picked from (UC-071, UC-073).
  final InvoiceCapture capture;

  /// How the project's archive reaches the phone, as a report's file does (UC-073).
  final ReportFiles files;

  /// Its figures at a glance.
  final Summary summary;

  /// Whether this phone keeps the conclusion and the project's buttons showing.
  final LocalConfig localConfig;

  /// What the user was told.
  final Notifications notifications;

  /// The project's newest entries, as many at a time as this phone shows (redix-app #105).
  final NewestEntries entries;

  /// What waits on this phone for the network.
  final Outbox outbox;

  /// What keeps the project's lists on the phone.
  final ProjectSync sync;

  /// The open project.
  final String projectId;

  /// The projects, among them this one.
  final Projects projects;

  /// Its accounts, among them what the signed-in user holds.
  final Accounts accounts;

  /// The screen's route.
  static const path = '/projects/:projectId';

  /// The project's name.
  static const titleKey = Key('home.title');

  /// The button beside Settings that hides the conclusion and the project's buttons, and shows them again (redix-app #91).
  static const collapseKey = Key('home.collapse');

  /// The route of the home of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId';

  /// Where [session] lands at app start and at sign-in, and nowhere else, so Switch project is never bounced (AC-37.1).
  static String landingOf(Session session) => session.defaultProjectId.isEmpty ? ProjectsScreen.path : pathOf(session.defaultProjectId);

  /// Where «إضافة قيد» from outside the app lands, the icon's menu and the home-screen widget alike (redix-app #86, the rule, D3): Add entry in the default project of
  /// [session] when the person may record there, its home when not, where the button is gray (R6, AC-59.6), and the project list when [projects] holds no default project
  /// the person may open (R3, AC-59.3). Signed out, the router opens sign-in first (AC-59.5).
  static String addEntryLandingOf(Session session, Projects projects) {
    final project = projects.byId(session.defaultProjectId);
    if (project.isNone || !project.mayOpen) {
      return ProjectsScreen.path;
    }
    return project.mayEnterExpenses ? AddEntryScreen.pathOf(project.id) : pathOf(project.id);
  }

  /// The card of the project [id].
  static Key cardKey(String id) => Key('home.card.$id');

  /// The line that says the project [id] is finished and read-only (redix-api 93).
  static Key finishedKey(String id) => Key('home.finished.$id');

  /// The way into the accounts of the project [id].
  static Key accountsKey(String id) => Key('home.accounts.$id');

  /// The way into the partners of the project [id].
  static Key partnersKey(String id) => Key('home.partners.$id');

  /// The way into the suppliers of the project [id].
  static Key suppliersKey(String id) => Key('home.suppliers.$id');

  /// The button that adds an entry to any table of the running project [id] (redix-app #84).
  static Key addEntryKey(String id) => Key('home.addEntry.$id');

  /// The button beside the entries that searches them, in the project [id].
  static Key searchEntriesKey(String id) => Key('home.searchEntries.$id');

  /// Show more, under the entries of the project [id]: as many again as show at a time (redix-app #105).
  static Key moreEntriesKey(String id) => Key('home.moreEntries.$id');

  /// The pages of the Project settings of the project [id], four buttons each, swiped sideways.
  static Key settingsPagesKey(String id) => Key('home.settingsPages.$id');

  /// The dot under the Project settings of the project [id] that stands for their page [index], from 0.
  static Key settingsDotKey(String id, int index) => Key('home.settingsDot.$id.$index');

  /// The spinner under the entries' heading while they are first read.
  static const entriesLoadingKey = Key('home.entriesLoading');

  /// The way to the reports of the project [id].
  static Key reportsKey(String id) => Key('home.reports.$id');

  /// The way into the item reports of the project [id] (the owner, 9 Nov 2026).
  static Key itemReportsKey(String id, SummarySide side) => Key('home.itemReports.${side.name}.$id');

  /// The way into the VAT refund of the project [id] (the owner, 9 Nov 2026).
  static Key vatKey(String id) => Key('home.vat.$id');

  /// What the signed-in user is called in the project, under its name (the owner, 9 Nov 2026).
  static const roleNameKey = Key('home.roleName');

  /// The way into the settings of the project [id]: a gear in the top bar (the owner, 8 and 9 Nov 2026).
  static Key sharedSettingsKey(String id) => Key('home.sharedSettings.$id');

  /// The way to what waits for a decision in the project [id].
  static Key approvalsKey(String id) => Key('home.approvals.$id');

  /// The line saying how many entries of the project [id] wait on this phone.
  static Key waitingKey(String id) => Key('home.waiting.$id');

  /// The way into the contracts of the project [id].
  static Key contractsKey(String id) => Key('home.contracts.$id');

  /// The card of the account [id], which the signed-in user holds.
  static Key custodyKey(String id) => Key('home.custody.$id');

  /// What the account [id] holds, on that card.
  static Key custodyBalanceKey(String id) => Key('home.custodyBalance.$id');

  /// The way into the documents of the project [id].
  static Key documentsKey(String id) => Key('home.documents.$id');

  /// The way into More info of the project [id], moved from Settings (the owner, 9 Nov 2026).
  static Key projectInfoKey(String id) => Key('home.projectInfo.$id');

  /// The button opening «سجل المشروع» of the project [id], for whoever holds its permission (redix-api #86).
  static Key projectHistoryKey(String id) => Key('home.projectHistory.$id');

  /// The way into what the signed-in user may do in the project [id], read only (the owner, 9 Nov 2026).
  static Key myPermissionsKey(String id) => Key('home.myPermissions.$id');

  /// The way into the users of the project [id], moved from Settings (the owner, 9 Nov 2026).
  static Key usersKey(String id) => Key('home.users.$id');

  /// «طلبات الصلاحيات» of the project [id], beside its users, for whoever manages them (redix-api #112 R3).
  static Key permissionRequestsKey(String id) => Key('home.permissionRequests.$id');

  /// The way into the categories and items of the project [id], moved from Settings (the owner, 9 Nov 2026).
  static Key categoriesKey(String id) => Key('home.categories.$id');

  /// The way into the payment methods of the project [id], moved from Settings (the owner, 9 Nov 2026).
  static Key paymentMethodsKey(String id) => Key('home.paymentMethods.$id');

  /// The way into the column sets of the project [id] (redix-api #193).
  static Key columnSetsKey(String id) => Key('home.columnSets.$id');

  /// The way into the lists of the project [id] (redix-api #193).
  static Key listsKey(String id) => Key('home.lists.$id');

  /// «تصدير الجداول» in the project [id]'s settings, for whoever holds «ملفات المشروع» (redix-api #193 R13).
  static Key exportTablesKey(String id) => Key('home.exportTables.$id');

  /// «استيراد ملف» in the project [id]'s settings, for whoever holds «ملفات المشروع» (redix-api #132, #193 R13): gray in a finished project.
  static Key importFileKey(String id) => Key('home.importFile.$id');

  /// «أرشفة المشروع» in the project [id]'s settings, where the grayed export of its settings was (UC-073 D10).
  static Key archiveKey(String id) => Key('home.archive.$id');

  /// «استرجاع المشروع» in the project [id]'s settings (UC-073 D10): gray in a finished project.
  static Key retrieveKey(String id) => Key('home.retrieve.$id');

  /// The heading over the entries of the project [id].
  static Key entriesHeadingKey(String id) => Key('home.entriesHeading.$id');

  /// The line saying the project [id] has no entries yet.
  static Key entriesEmptyKey(String id) => Key('home.entriesEmpty.$id');

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    widget.projects.loadOnOpen();
    widget.accounts.loadOnOpen();
    widget.entries.openFirstPage();
    widget.projects.addListener(_leaveIfGone);
    widget.entries.addListener(_showOnTheWidget);
    unawaited(widget.sync.refresh(widget.projectId));
  }

  @override
  void dispose() {
    widget.projects.removeListener(_leaveIfGone);
    widget.entries.removeListener(_showOnTheWidget);
    super.dispose();
  }

  /// Hands the home-screen widget the newest entries each time they are read, as many as show at a time, so it lists what «آخر القيود» lists (redix-app #86 R9, D8). A
  /// read that failed leaves the widget as it was (G6).
  void _showOnTheWidget() {
    final entries = widget.entries;
    if (!entries.isLoading && entries.message.isEmpty) {
      unawaited(LauncherAddEntry.showEntries(widget.projects.byId(widget.projectId), entries.firstPage, entries.answeredAt, Words.of(context)));
    }
  }

  /// They may be taken out of the project at any time, and then the project is gone from their list; or made inactive in it, which they learn at the latest at the next
  /// renewal of their session, and then the project list replaces the project's screen (redix-api #126 D2, R4).
  void _leaveIfGone() {
    final projects = widget.projects;
    if (!projects.isLoading && projects.message.isEmpty && !projects.all.any((project) => project.id == widget.projectId && project.mayOpen)) {
      context.go(ProjectsScreen.path);
    }
  }

  /// Opens the screen at [path] of [project], and on coming back reads again the project, which may have changed there, and what the home shows besides it.
  Future<void> _open(String path, Project project) async {
    await context.push(path, extra: project);
    await Future.wait([widget.projects.load(), _readAgain()]);
  }

  /// Imports a project file into [project] (UC-071), then reads again what the home shows, which the file may have filled.
  Future<void> _importFile(Project project) async {
    await importProjectFile(context, project, widget.projects, widget.capture);
    await _readAgain();
  }

  /// Retrieves an archive over [project] (UC-073), then reads again what the home shows, which the archive replaced.
  Future<void> _retrieve(Project project) async {
    await retrieveProject(context, project, widget.projects, widget.capture);
    await _readAgain();
  }

  void _toggleDetails() {
    widget.localConfig.toggleHomeDetails();
    setState(() {});
  }

  /// Reads again what home shows besides the project: its figures, the latest entries and the accounts.
  Future<void> _readAgain() => Future.wait([widget.summary.load(), widget.entries.load(), widget.accounts.load()]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final showsDetails = widget.localConfig.showsHomeDetails;
    return Scaffold(
      appBar: AppBar(
        title: ListenableBuilder(
          listenable: widget.projects,
          builder: (context, _) {
            final project = widget.projects.byId(widget.projectId);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(project.name, key: HomeScreen.titleKey),
                if (project.roleName.isNotEmpty) Text(project.roleName, key: HomeScreen.roleNameKey, style: Theme.of(context).textTheme.bodySmall),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            key: HomeScreen.collapseKey,
            tooltip: showsDetails ? words.homeHideDetails : words.homeShowDetails,
            icon: Icon(showsDetails ? Icons.unfold_less : Icons.unfold_more, key: HomeScreen.collapseKey.icon),
            onPressed: _toggleDetails,
          ),
          ListenableBuilder(
            listenable: widget.projects,
            builder: (context, _) {
              final project = widget.projects.byId(widget.projectId);
              return IconButton(
                key: HomeScreen.sharedSettingsKey(widget.projectId),
                tooltip: words.sharedSettingsTitle,
                icon: Icon(Icons.settings_outlined, key: HomeScreen.sharedSettingsKey(widget.projectId).icon),
                onPressed: project.isNone ? null : () => _open(SharedSettingsScreen.path, project),
              );
            },
          ),
          NotificationsBell(notifications: widget.notifications),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.projects,
        builder: (context, _) {
          final project = widget.projects.byId(widget.projectId);
          return project.isNone
              ? const SizedBox.shrink()
              : BottomButton.add(buttonKey: HomeScreen.addEntryKey(widget.projectId), label: words.entriesNew, onPressed: project.mayEnterExpenses ? () => _open(AddEntryScreen.pathOf(widget.projectId), project) : null);
        },
      ),
      body: ApiListBody(
        list: widget.projects,
        emptyText: '',
        alsoRefresh: _readAgain,
        keeps: (project) => project.id == widget.projectId,
        itemBuilder: (project) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListenableBuilder(
              listenable: widget.outbox,
              builder: (context, _) {
                final waiting = widget.outbox.of(project.id).length;
                return waiting == 0
                    ? const SizedBox.shrink()
                    : Card.filled(
                        key: HomeScreen.waitingKey(project.id).card,
                        child: ListTile(
                          key: HomeScreen.waitingKey(project.id),
                          title: Text('${words.offlineTitle} · $waiting', key: HomeScreen.waitingKey(project.id).title),
                          onTap: () => context.push(WaitingScreen.pathOf(project.id)),
                        ),
                      );
              },
            ),
            if (showsDetails) SummaryCard(
              project: project,
              summary: widget.summary,
              onApprovals: () => _open(ApprovalsScreen.pathOf(project.id), project),
            ),
            CustodyCard(accounts: widget.accounts),
            LatestEntries(project: project, entries: widget.entries, onOpen: (path) => _open(path, project), onRemoved: _readAgain),
            if (showsDetails)
              ProjectSettingsCard(
                key: HomeScreen.cardKey(project.id),
                project: project,
                onOpen: (path) => _open(path, project),
                onExportTables: () => exportProjectTables(context, project, widget.files),
                onImportFile: () => _importFile(project),
                onArchive: () => archiveProject(context, project, widget.files),
                onRetrieve: () => _retrieve(project),
              ),
          ],
        ),
      ),
    );
  }
}

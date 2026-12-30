// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.


import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../accounts/offered_accounts.dart';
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
import '../reports/summary.dart';
import '../reports/waiting_figures.dart';
import 'summary_card.dart';
import '../projects/project.dart';
import '../projects/project_settings_card.dart';
import '../projects/projects.dart';
import '../projects/projects_screen.dart';
import '../settings/shared_settings_screen.dart';
import '../ui/api_list_body.dart';
import '../ui/bottom_button.dart';
import '../ui/next_page.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import '../config/local_config.dart';
import '../launcher/launcher_add_entry.dart';
import '../format/parts_line.dart';

/// The home of the open project (UC-010): the project, with what the user's permissions allow in it (AC-36.2). Each later use case adds to it.
class HomeScreen extends StatefulWidget {
  /// The home of the project [projectId], one of [projects], with [accounts], those the signed-in user's expense may be paid from.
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
    required this.waiting,
    required this.localConfig,
    required this.session,
  });

  /// The session the home's changes go through: coming back from another screen reads again only when it sent a change the API accepted there (redix-app #122 R8).
  final Session session;

  /// Its figures at a glance.
  final Summary summary;

  /// What waits for approval in it.
  final Waiting waiting;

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

  /// The accounts the signed-in user's expense may be paid from, among them what they hold, read with or without See accounts (redix-api findings row 638).
  final OfferedAccounts accounts;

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
    if (!project.mayOpen) {
      return ProjectsScreen.path;
    }
    return project.mayEnterEntries ? AddEntryScreen.pathOf(project.id) : pathOf(project.id);
  }

  /// The card of the project [id].
  static Key cardKey(String id) => Key('home.card.$id');

  /// The line that says the project [id] is finished and read-only (redix-api 93).
  static Key finishedKey(String id) => Key('home.finished.$id');

  /// The way into the accounts of the project [id].
  static Key accountsKey(String id) => Key('home.accounts.$id');

  /// The way into the suppliers of the project [id].
  static Key suppliersKey(String id) => Key('home.suppliers.$id');

  /// The button that adds an entry to any table of the running project [id] (redix-app #84).
  static Key addEntryKey(String id) => Key('home.addEntry.$id');

  /// The button beside the entries that searches them, in the project [id].
  static Key searchEntriesKey(String id) => Key('home.searchEntries.$id');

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

  /// The way into the report of the built-in item [itemId] of the project [id], رأس المال or توزيعات الأرباح (redix-api #226 A2).
  static Key builtInKey(String id, String itemId) => Key('home.builtIn.$itemId.$id');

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

  /// «طلبات الانضمام» of the project [id], beside its permission requests, gray without seeJoinRequests (redix-api #202 D3, G7, #208 R1).
  static Key joinRequestsKey(String id) => Key('home.joinRequests.$id');

  /// The way into the payment methods of the project [id], moved from Settings (the owner, 9 Nov 2026).
  static Key paymentMethodsKey(String id) => Key('home.paymentMethods.$id');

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
    widget.projects.loadOnOpenOnce();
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

  /// Opens the screen at [path] of [project], and on coming back, once the API accepted a change there, reads again the project and what the home shows besides it
  /// (redix-app #122 R8, D2).
  Future<void> _open(String path, Project project) async {
    if (await widget.session.changedWhile(context.push(path, extra: project))) {
      await Future.wait([widget.projects.load(), _readAgain()]);
    }
  }

  void _toggleDetails() {
    widget.localConfig.toggleHomeDetails();
    setState(() {});
  }

  /// Reads again what home shows besides the project: its figures and what waits, which read nothing while folded (redix-app #122 R7), the latest entries and the
  /// accounts.
  Future<void> _readAgain() => Future.wait([widget.summary.load(), widget.waiting.load(), widget.entries.load(), widget.accounts.load()]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final showsDetails = widget.localConfig.showsHomeDetails;
    return ListenableBuilder(
      listenable: widget.projects,
      builder: (context, _) {
        final project = widget.projects.byId(widget.projectId);
        return Scaffold(
          appBar: AppBar(
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(project.name, key: HomeScreen.titleKey),
                if (project.roleName.isNotEmpty) Text(project.roleName, key: HomeScreen.roleNameKey, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            actions: [
              IconButton(
                key: HomeScreen.collapseKey,
                tooltip: showsDetails ? words.homeHideDetails : words.homeShowDetails,
                icon: Icon(showsDetails ? Icons.unfold_less : Icons.unfold_more, key: HomeScreen.collapseKey.icon),
                onPressed: _toggleDetails,
              ),
              IconButton(
                key: HomeScreen.sharedSettingsKey(widget.projectId),
                tooltip: words.sharedSettingsTitle,
                icon: Icon(Icons.settings_outlined, key: HomeScreen.sharedSettingsKey(widget.projectId).icon),
                onPressed: project.isNone ? null : () => _open(SharedSettingsScreen.path, project),
              ),
              NotificationsBell(notifications: widget.notifications),
            ],
          ),
          bottomNavigationBar: project.isNone
              ? const SizedBox.shrink()
              : BottomButton.add(
                  buttonKey: HomeScreen.addEntryKey(widget.projectId),
                  label: words.entriesNew,
                  onPressed: () => _open(AddEntryScreen.pathOf(widget.projectId), project),
                  reason: project.mayEnterEntries ? '' : project.refusal(Permission.recordEntries, words),
                ),
          body: NextPageOnScroll(
            list: widget.entries,
            child: ApiListBody(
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
                                title: Text(partsLine([words.offlineTitle, '$waiting']), key: HomeScreen.waitingKey(project.id).title),
                                onTap: () => context.push(WaitingScreen.pathOf(project.id)),
                              ),
                            );
                    },
                  ),
                  if (showsDetails) SummaryCard(
                    project: project,
                    summary: widget.summary,
                    waiting: widget.waiting,
                    onApprovals: () => _open(ApprovalsScreen.pathOf(project.id), project),
                    onOpen: (path) => _open(path, project),
                  ),
                  CustodyCard(accounts: widget.accounts),
                  LatestEntries(project: project, entries: widget.entries, onOpen: (path) => _open(path, project), onRemoved: _readAgain),
                  if (showsDetails)
                    ProjectSettingsCard(
                      key: HomeScreen.cardKey(project.id),
                      project: project,
                      onOpen: (path) => _open(path, project),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/reports/quarter_picker.dart';
import 'package:redix/reports/vat_statement_screen.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/documents/documents_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/partners/movements_screen.dart';
import 'package:redix/partners/partners_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/reports/report_files.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/sharing/share_screen.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/suppliers/suppliers_screen.dart';

import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// A step from the projects list towards where a control shows.
typedef Step = Future<void> Function(WidgetTester tester, FakeApi api, FakeCapture capture);

/// A control the app shows only to whoever holds [permission], reached by [steps] once [arrange] has filled the API.
typedef Gate = ({String name, Permission permission, void Function(FakeApi api) arrange, List<Step> steps, Finder Function(FakeApi api) control});

const _project = 'project-0';

/// Every permission there is: the admin's, and all a person can hold in a project.
const _every = [...admin, ...managerAndFinance, 'removeApprovedEntries', 'seeProjectHistory'];

Step _tap(Finder Function(FakeApi api) target) => (tester, api, capture) async {
  await bringIntoView(tester, target(api));
  await act(tester, api, () => tester.tap(target(api)));
};

/// Taps the widget keyed [key], swiping the home's Project settings to its page first when it is one of their buttons.
Step _tapKey(Key key) => (tester, api, capture) async {
  await showProjectSetting(tester, key);
  await _tap((_) => find.byKey(key))(tester, api, capture);
};

/// Swipes the home's Project settings to the page of the button keyed [key], through every page when no page holds it.
Step _swipeTo(Key key) => (tester, api, capture) => showProjectSetting(tester, key);

final _openProject = _tapKey(ProjectsScreen.cardKey(_project));

Future<void> _shareAPicture(WidgetTester tester, FakeApi api, FakeCapture capture) async {
  capture.share(PickedFile('receipt.png', '', Uint8List.fromList(onePixelPng)));
  await act(tester, api, () async {});
}

void _nothing(FakeApi api) {}

/// The general table of the one item of the project's one category.
String _firstTable(FakeApi api) => _first((api.categories[_project]!.single['items']! as List<Map<String, Object>>).single['subgroups']! as List<Map<String, Object>>);

Finder Function(FakeApi api) _key(Key key) => (_) => find.byKey(key);

/// The button keyed [key] in its working state: a screen's add button shows grayed without the permission rather than hidden (the owner, 8 Nov 2026; issue #85), as do the
/// reports' buttons, a menu's choices among them, and a contract's card (redix-api #131).
Finder Function(FakeApi api) _enabled(Key key) => (_) => find.byWidgetPredicate((widget) => widget.key == key && works(widget));

String _first(List<Map<String, Object>>? rows) => rows!.first['id']! as String;

/// Opens the ⋮ of the project's first contract, which holds what keeping the settings allows and its files, gray without «يُصدر التقارير» (the owner, 12 Nov 2026; redix-api #131).
Future<void> _openContractMenu(WidgetTester tester, FakeApi api, FakeCapture capture) => _tapKey(ContractsScreen.menuKey(_first(api.contracts[_project])))(tester, api, capture);

final _summaryWithAnItem = <String, Object>{
  ...FakeApi().summaryAnswer,
  'categories': [
    {
      'id': 'category-1',
      'name': 'التشطيب',
      'standsAlone': false,
      'total': 3000,
      'entryCount': 0,
      'items': [
        {'id': 'item-1', 'name': 'البلاط', 'total': 3000, 'entryCount': 1, 'tableCount': 1},
      ],
    },
  ],
};

final List<Gate> _gates = [
  (name: 'Registered projects in the settings', permission: Permission.approveProjects, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.sharedSettingsKey(_project))], control: _key(SharedSettingsScreen.registeredKey)),
  (name: 'Users on the home', permission: Permission.manageUsers, arrange: _nothing, steps: [_openProject, _swipeTo(HomeScreen.usersKey(_project))], control: _key(HomeScreen.usersKey(_project))),
  (
    name: '«طلبات الصلاحيات» on the home (redix-api #112)',
    permission: Permission.manageUsers,
    arrange: _nothing,
    steps: [_openProject, _swipeTo(HomeScreen.permissionRequestsKey(_project))],
    control: _key(HomeScreen.permissionRequestsKey(_project)),
  ),
  (name: 'Add unit in More info', permission: Permission.manageProject, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.projectInfoKey(_project))], control: _key(ProjectInfoScreen.addUnitKey)),
  (
    name: 'Rename project in More info',
    permission: Permission.manageProject,
    arrange: _nothing,
    steps: [_openProject, _tapKey(HomeScreen.projectInfoKey(_project))],
    control: _key(ProjectInfoScreen.nameMenuKey),
  ),
  (name: 'Close project in More info', permission: Permission.manageProject, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.projectInfoKey(_project))], control: _key(ProjectInfoScreen.closeKey)),
  (name: 'A unit\'s menu in More info', permission: Permission.manageProject, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.projectInfoKey(_project))], control: _key(ProjectInfoScreen.unitMenuKey('$_project-unit-0'))),
  (name: 'The description in More info', permission: Permission.manageProject, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.projectInfoKey(_project))], control: _key(ProjectInfoScreen.saveDescriptionKey)),
  (
    name: 'An enabled Add a document',
    permission: Permission.manageProject,
    arrange: _nothing,
    steps: [_openProject, _tapKey(HomeScreen.documentsKey(_project))],
    control: _enabled(DocumentsScreen.addKey),
  ),
  (
    name: 'Remove a document',
    permission: Permission.manageProject,
    arrange: (api) => api.documentRows.add({
      'id': 'permit',
      'name': 'رخصة البناء',
      'group': 'التراخيص',
      'attachmentId': 'attachment-permit',
      'fileName': 'permit.pdf',
      'contentType': 'application/pdf',
      'sizeBytes': 4,
      'uploadedAt': '2026-11-07T20:00:00Z',
    }),
    steps: [_openProject, _tapKey(HomeScreen.documentsKey(_project))],
    control: _key(DocumentsScreen.documentKey('permit').swipe),
  ),
  (name: 'Categories and items on the home', permission: Permission.manageStructure, arrange: _nothing, steps: [_openProject, _swipeTo(HomeScreen.categoriesKey(_project))], control: _key(HomeScreen.categoriesKey(_project))),
  (name: 'Payment methods on the home', permission: Permission.manageSettings, arrange: _nothing, steps: [_openProject, _swipeTo(HomeScreen.paymentMethodsKey(_project))], control: _key(HomeScreen.paymentMethodsKey(_project))),
  (name: 'An enabled Add an account', permission: Permission.manageSettings, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.accountsKey(_project))], control: _enabled(AccountsScreen.addKey)),
  (
    name: 'An account\'s menu',
    permission: Permission.manageSettings,
    arrange: (api) => api.addAccount(_project, 'حساب المؤسسة'),
    steps: [_openProject, _tapKey(HomeScreen.accountsKey(_project))],
    control: (api) => find.byKey(AccountsScreen.menuKey(_first(api.accounts[_project]))),
  ),
  (name: 'An enabled Add a partner', permission: Permission.manageSettings, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.partnersKey(_project))], control: _enabled(PartnersScreen.addKey)),
  (
    name: 'Edit a partner',
    permission: Permission.manageSettings,
    arrange: (api) => api.addPartner(_project, 'A'),
    steps: [_openProject, _tapKey(HomeScreen.partnersKey(_project))],
    control: (api) => find.byKey(PartnersScreen.menuKey(_first(api.partners[_project]))),
  ),
  (name: 'An enabled Add a supplier', permission: Permission.manageSettings, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.suppliersKey(_project))], control: _enabled(SuppliersScreen.addKey)),
  (
    name: 'A supplier\'s menu',
    permission: Permission.manageSettings,
    arrange: (api) => api.addSupplier(_project, 'شركة A للتجارة'),
    steps: [_openProject, _tapKey(HomeScreen.suppliersKey(_project))],
    control: (api) => find.byKey(SuppliersScreen.menuKey(_first(api.suppliers[_project]))),
  ),
  (name: 'An enabled Add a contract', permission: Permission.manageSettings, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.contractsKey(_project))], control: _enabled(ContractsScreen.addKey)),
  (
    name: 'A contract\'s Edit, in its ⋮',
    permission: Permission.manageSettings,
    arrange: (api) => api.addContract(_project, 'مؤسسة البلاط', value: 40000),
    steps: [_openProject, _tapKey(HomeScreen.contractsKey(_project)), _openContractMenu],
    control: _key(ContractsScreen.editKey),
  ),
  (
    name: 'Quick add in the supplier picker',
    permission: Permission.addSupplier,
    arrange: (api) => api.addItem(api.addCategory(_project, 'التشطيب'), 'البلاط'),
    steps: [
      _openProject,
      _tapKey(HomeScreen.addEntryKey(_project)),
      _tapKey(AddEntryScreen.tableKey),
      _tap((api) => find.byKey(TablePicker.optionKey(_firstTable(api)))),
      _tapKey(AddEntryScreen.supplierKey),
    ],
    control: _key(SupplierPicker.quickAddKey),
  ),
  (name: 'An enabled إضافة قيد on the home', permission: Permission.recordEntries, arrange: _nothing, steps: [_openProject], control: _enabled(HomeScreen.addEntryKey(_project))),
  (
    name: 'An enabled Edit on one\'s own draft',
    permission: Permission.recordEntries,
    arrange: (api) => api.addEntry(status: 'draft'),
    steps: [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project)), _tapKey(EntriesScreen.rowKey('entry-0'))],
    control: _enabled(AddEntryScreen.changeKey),
  ),
  (
    name: 'The swipe that deletes one\'s own draft',
    permission: Permission.deleteEntries,
    arrange: (api) => api.addEntry(status: 'draft'),
    steps: [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project))],
    control: _key(EntriesScreen.rowKey('entry-0').swipe),
  ),
  (
    name: 'The camera in إضافة قيد',
    permission: Permission.attachFiles,
    arrange: _nothing,
    steps: [_openProject, _tapKey(HomeScreen.addEntryKey(_project))],
    control: _key(AddEntryScreen.cameraKey),
  ),
  (
    name: 'A contract\'s Add document',
    permission: Permission.attachFiles,
    arrange: _nothing,
    steps: [_openProject, _tapKey(HomeScreen.contractsKey(_project)), _tapKey(ContractsScreen.addKey)],
    control: _key(ContractsScreen.addDocumentKey),
  ),
  (name: 'A shared file as a new expense', permission: Permission.attachFiles, arrange: _nothing, steps: [_shareAPicture], control: _key(ShareScreen.newEntryKey)),
  (
    name: 'An enabled Edit on someone else\'s entry',
    permission: Permission.manageAnyEntry,
    arrange: (api) => api.addEntry(isMine: false),
    steps: [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project)), _tapKey(EntriesScreen.rowKey('entry-0'))],
    control: _enabled(AddEntryScreen.changeKey),
  ),
  (name: 'An enabled Reports on the home', permission: Permission.seeReports, arrange: _nothing, steps: [_openProject, _swipeTo(HomeScreen.reportsKey(_project))], control: _enabled(HomeScreen.reportsKey(_project))),
  (
    name: 'An enabled المصروفات on the home',
    permission: Permission.seeReports,
    arrange: _nothing,
    steps: [_openProject, _swipeTo(HomeScreen.itemReportsKey(_project, SummarySide.expenses))],
    control: _enabled(HomeScreen.itemReportsKey(_project, SummarySide.expenses)),
  ),
  (
    name: 'An enabled الإيرادات on the home',
    permission: Permission.seeReports,
    arrange: _nothing,
    steps: [_openProject, _swipeTo(HomeScreen.itemReportsKey(_project, SummarySide.revenue))],
    control: _enabled(HomeScreen.itemReportsKey(_project, SummarySide.revenue)),
  ),
  (
    name: 'A contract that opens its own table',
    permission: Permission.seeReports,
    arrange: (api) => api.addContract(_project, 'مبلط الغربية', value: 34000),
    steps: [_openProject, _tapKey(HomeScreen.contractsKey(_project))],
    control: (api) => _enabled(ContractsScreen.nameKey(_first(api.contracts[_project])).body)(api),
  ),
  (
    name: 'A contract\'s working files, in its ⋮ on Contracts',
    permission: Permission.generateReports,
    arrange: (api) => api.addContract(_project, 'مبلط الغربية', value: 34000),
    steps: [_openProject, _tapKey(HomeScreen.contractsKey(_project)), _openContractMenu],
    control: _enabled(ContractsScreen.fileKey(ReportFileKind.pdf)),
  ),
  (
    name: 'A periodic report\'s working files',
    permission: Permission.generateReports,
    arrange: (api) => api
      ..periodicRows.add({'number': 1, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 140})
      ..periodicAnswer = issuedReport(),
    steps: [_openProject, _tapKey(HomeScreen.reportsKey(_project)), _tapKey(ReportsScreen.periodicKey(1))],
    control: _enabled(ReportFileButtons.buttonKey('report-1', ReportFileKind.pdf)),
  ),
  (
    name: 'The VAT statement\'s working files',
    permission: Permission.generateReports,
    arrange: _nothing,
    steps: [_openProject, (tester, api, capture) => openFromTheHome(tester, api, VatStatementScreen.pathOf(_project))],
    control: _enabled(ReportFileButtons.buttonKey(VatStatementScreen.fileNameOf(quarterOf(riyadhToday())), ReportFileKind.excel)),
  ),
  (
    name: 'An item report\'s working files',
    permission: Permission.generateReports,
    arrange: (api) => api.summaryAnswer = _summaryWithAnItem,
    steps: [_openProject, _tapKey(HomeScreen.itemReportsKey(_project, SummarySide.expenses)), _tapKey(ItemReportsScreen.categoryKey('category-1')), _tapKey(ItemReportsScreen.itemKey('item-1'))],
    control: _enabled(ReportFileButtons.buttonKey('البلاط', ReportFileKind.pdf)),
  ),
  (name: 'An enabled Issue a periodic report', permission: Permission.generateReports, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.reportsKey(_project))], control: _enabled(ReportsScreen.issueKey)),
  (name: 'Approvals on the project card', permission: Permission.approveEntries, arrange: _nothing, steps: [_openProject, _swipeTo(HomeScreen.approvalsKey(_project))], control: _key(HomeScreen.approvalsKey(_project))),
  (
    name: '«تحميل ملف المشروع», «أرشفة المشروع» and «استرجاع المشروع» on the project card (UC-073 D10)',
    permission: Permission.manageProjectFiles,
    arrange: _nothing,
    steps: [_openProject, _swipeTo(HomeScreen.archiveKey(_project))],
    control: _key(HomeScreen.archiveKey(_project)),
  ),
  (
    name: '«سجل المشروع» on the project card (redix-api #86)',
    permission: Permission.seeProjectHistory,
    arrange: _nothing,
    steps: [_openProject, _swipeTo(HomeScreen.projectHistoryKey(_project))],
    control: _key(HomeScreen.projectHistoryKey(_project)),
  ),
  (
    name: 'Approve, reached from a notification',
    permission: Permission.approveEntries,
    arrange: (api) => api
      ..addPending()
      ..addNotification(),
    steps: [_openProject, _tapKey(NotificationsBell.buttonKey), _tapKey(NotificationsScreen.rowKey('notification-0'))],
    control: _key(ApprovalsScreen.approveKey('entry-0')),
  ),
  (
    name: 'What waits on the summary',
    permission: Permission.approveEntries,
    arrange: (api) => api.summaryAnswer = {...api.summaryAnswer, 'waiting': waiting(expensesCount: 2, expensesAmount: 200)},
    steps: [_openProject],
    control: _key(SummaryCard.pendingKey),
  ),
  (
    name: 'Remove an approved entry (redix-api #119)',
    permission: Permission.removeApprovedEntries,
    arrange: (api) => api.addEntry(status: 'approved'),
    steps: [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project)), _tapKey(EntriesScreen.rowKey('entry-0'))],
    control: _key(AddEntryScreen.removeKey),
  ),
  (
    name: 'Swipe away an approved entry (redix-api #119)',
    permission: Permission.removeApprovedEntries,
    arrange: (api) => api.addEntry(status: 'approved'),
    steps: [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project))],
    control: _key(EntriesScreen.rowKey('entry-0').bar),
  ),
  (
    name: 'Swipe away a capital movement (redix-api #119)',
    permission: Permission.removeApprovedEntries,
    arrange: (api) => api
      ..addPartner(_project, 'A')
      ..addMovement(),
    steps: [_openProject, _tapKey(HomeScreen.partnersKey(_project)), _tap((api) => find.byKey(PartnersScreen.nameKey(_first(api.partners[_project]))))],
    control: _key(MovementsScreen.rowKey('movement-0').bar),
  ),
  (
    name: 'An enabled تحديث on Accounts (redix-app #89)',
    permission: Permission.moveMoney,
    arrange: (api) => api.addAccount(_project, 'البنك'),
    steps: [_openProject, _tapKey(HomeScreen.accountsKey(_project))],
    control: _enabled(AccountsScreen.updateKey),
  ),
  (
    name: 'An enabled Transfer on Accounts (redix-app #89, D1)',
    permission: Permission.moveMoney,
    arrange: (api) => api
      ..addAccount(_project, 'البنك')
      ..addAccount(_project, 'كاش'),
    steps: [_openProject, _tapKey(HomeScreen.accountsKey(_project))],
    control: _enabled(AccountsScreen.transferKey),
  ),
  (
    name: 'A partner in Add entry\'s table list',
    permission: Permission.moveMoney,
    arrange: (api) => api.addPartner(_project, 'A'),
    steps: [_openProject, _tapKey(HomeScreen.addEntryKey(_project)), _tapKey(AddEntryScreen.tableKey)],
    control: (api) => find.byKey(TablePicker.optionKey(api.partners[_project]!.single['id']! as String)),
  ),
  (
    name: 'A revenue item in Add entry\'s table list',
    permission: Permission.moveMoney,
    arrange: (api) => api.addItem(api.addCategory(_project, 'الإيرادات'), 'إيرادات أخرى', type: 'otherRevenue'),
    steps: [_openProject, _tapKey(HomeScreen.addEntryKey(_project)), _tapKey(AddEntryScreen.tableKey)],
    control: (api) => find.byKey(TablePicker.categoryKey('الإيرادات')),
  ),
];

void main() {
  Future<FakeApi> open(WidgetTester tester, Gate gate, List<String> permissions) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()
      ..permissions = permissions
      ..addProject('مشروع A', permissions: permissions, units: ['الفلة']);
    gate.arrange(api);
    final capture = FakeCapture();
    await pumpRedix(tester, api, stored: {'session': keptSession}, capture: capture);
    for (final step in gate.steps) {
      await step(tester, api, capture);
    }
    return api;
  }

  test('findings row 134: every permission that hides or grays a control has one here; readProject is membership itself, and chargeAnyAccount only widens the accounts offered (a partner is ticked as a table since redix-api #184)', () {
    expect({for (final gate in _gates) gate.permission}, Permission.values.toSet().difference({Permission.readProject, Permission.chargeAnyAccount}));
  });

  for (final gate in _gates) {
    testWidgets('FR-03: ${gate.name} shows to whoever holds ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, _every);

      expect(gate.control(api), findsWidgets);
    });

    testWidgets('FR-03: ${gate.name} is not shown without ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, [for (final permission in _every) if (permission != gate.permission.name) permission]);

      expect(gate.control(api), findsNothing);
    });
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/auth/permission_group.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/documents/documents_screen.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/quarter_picker.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/reports/report_file_kind.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/reports/summary_side.dart';
import 'package:redix/reports/vat_statement_screen.dart';
import 'package:redix/payment_methods/payment_methods_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/sharing/share_screen.dart';
import 'package:redix/structure/side.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/suppliers/suppliers_screen.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/join_requests/join_requests_screen.dart';
import 'package:redix/users/new_user_screen.dart';
import 'package:redix/users/permission_requests_screen.dart';
import 'package:redix/users/table_ticks.dart';
import 'package:redix/users/user_permissions_screen.dart';
import 'package:redix/users/users_screen.dart';

import '../app_harness.dart';

/// A step from the projects list towards where a control shows.
typedef Step = Future<void> Function(WidgetTester tester, FakeApi api, FakeCapture capture);

/// What whoever holds [permission] may use, reached by [steps] once [arrange] has filled the API: a control drawn for everyone, working for its holder and gray for
/// anyone else (redix-api #208 R1), or, in [_appearances], what only its holder is shown.
typedef Gate = ({String name, Permission permission, void Function(FakeApi api) arrange, List<Step> steps, Finder Function(FakeApi api) control});

const _project = 'project-0';

/// The person whose ⋮ and Permissions a gate opens on Users.
const _person = 'user-1';

/// Every permission there is.
final _every = [for (final permission in Permission.values) permission.name];

Step _tap(Finder Function(FakeApi api) target) => (tester, api, capture) async {
  await bringIntoView(tester, target(api));
  await act(tester, api, () => tester.tap(target(api)));
};

/// Taps the widget keyed [key], swiping the home's Project settings to its page first when it is one of their buttons.
Step _tapKey(Key key) => (tester, api, capture) async {
  await showProjectSetting(tester, key);
  await _tap((_) => find.byKey(key))(tester, api, capture);
};

/// Swipes the home's Project settings to the page of the button keyed [key].
Step _swipeTo(Key key) => (tester, api, capture) => showProjectSetting(tester, key);

final _openProject = _tapKey(ProjectsScreen.cardKey(_project));

/// Opens the project and, from its Project settings, the screen of the button keyed [tile].
List<Step> _on(Key Function(String projectId) tile) => [_openProject, _tapKey(tile(_project))];

/// Opens the project's entry `entry-0`.
final _openEntry = [_openProject, _tapKey(HomeScreen.searchEntriesKey(_project)), _tapKey(EntriesScreen.rowKey('entry-0'))];

/// Opens [_person]'s Permissions on Users.
final _openPermissions = [..._on(HomeScreen.usersKey), _tapKey(UsersScreen.menuKey(_person)), _tapKey(UsersScreen.permissionsKey)];

Future<void> _shareAPicture(WidgetTester tester, FakeApi api, FakeCapture capture) async {
  capture.share(PickedFile('receipt.png', '', Uint8List.fromList(onePixelPng)));
  await act(tester, api, () async {});
}

void _nothing(FakeApi api) {}

/// The first table of the one item of the project's one category.
/// Add entry with the first table chosen, which asks its columns (findings row 518).
final List<Step> _onATable = [..._on(HomeScreen.addEntryKey), _tapKey(AddEntryKeys.tableKey), _tap((api) => find.byKey(TablePicker.optionKey(_firstTable(api))))];

String _firstTable(FakeApi api) => FakeApi.firstTableOf((api.categories[_project]!.single['items']! as List<Map<String, Object>>).single);

Finder Function(FakeApi api) _key(Key key) => (_) => find.byKey(key);

String _first(List<Map<String, Object>>? rows) => rows!.first['id']! as String;

void _anAccount(FakeApi api) => api.addAccount(_project, 'البنك');

void _aSupplier(FakeApi api) => api.addSupplier(_project, 'شركة A للتجارة');

void _aContract(FakeApi api) => api.addContract(_project, 'مبلط الغربية', value: 34000);

void _aPaymentMethod(FakeApi api) => api.addPaymentMethod(_project, 'نقد');

void _aCategoryWithAnItem(FakeApi api) => api.addItem(api.addCategory(_project, 'التشطيب'), 'البلاط');

void _aDocument(FakeApi api) => api.documentRows.add({
  'id': 'permit',
  'name': 'رخصة البناء',
  'group': 'التراخيص',
  'attachmentId': 'attachment-permit',
  'fileName': 'permit.pdf',
  'contentType': 'application/pdf',
  'sizeBytes': 4,
  'uploadedAt': '2026-11-07T20:00:00Z',
});

/// B in the project, holding what every member holds, beside the signed-in manager, in a project whose رأس المال has the table خالد.
void _aPerson(FakeApi api) {
  api.addUser('A', email: 'owner@example.com');
  api.give(api.addUser('B', email: 'b@example.com'), _project, member);
  api.addCapital(_project, ['خالد']);
}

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

/// A home tile, gray without [permission].
Gate _tile(String name, Permission permission, Key Function(String projectId) tile) =>
    (name: name, permission: permission, arrange: _nothing, steps: [_openProject, _swipeTo(tile(_project))], control: _key(tile(_project)));

final List<Gate> _gates = [
  (name: 'Registered projects in the settings', permission: Permission.approveProjects, arrange: _nothing, steps: [_openProject, _tapKey(HomeScreen.sharedSettingsKey(_project))], control: _key(SharedSettingsScreen.registeredKey)),
  _tile('Contracts on the home', Permission.seeContracts, HomeScreen.contractsKey),
  _tile('Reports on the home', Permission.seeReports, HomeScreen.reportsKey),
  _tile('المصروفات on the home', Permission.seeExpenses, (id) => HomeScreen.itemReportsKey(id, SummarySide.expenses)),
  _tile('الإيرادات on the home', Permission.seeRevenue, (id) => HomeScreen.itemReportsKey(id, SummarySide.revenue)),
  _tile('رأس المال on the home (redix-api #226 D9)', Permission.seePartnersEquity, (id) => HomeScreen.builtInKey(id, '$id-capital')),
  _tile('Suppliers on the home', Permission.seeSuppliers, HomeScreen.suppliersKey),
  _tile('Accounts on the home', Permission.seeAccounts, HomeScreen.accountsKey),
  _tile('VAT refund on the home (redix-app #113)', Permission.seeVat, HomeScreen.vatKey),
  _tile('Approvals on the home', Permission.seeApprovals, HomeScreen.approvalsKey),
  _tile('Documents on the home', Permission.seeDocuments, HomeScreen.documentsKey),
  _tile('«سجل المشروع» on the home (redix-api #86)', Permission.seeProjectHistory, HomeScreen.projectHistoryKey),
  _tile('Users on the home', Permission.seeUsers, HomeScreen.usersKey),
  _tile('«طلبات الصلاحيات» on the home (redix-api #112)', Permission.seePermissionRequests, HomeScreen.permissionRequestsKey),
  _tile('«طلبات الانضمام» on the home (UC-075)', Permission.seeJoinRequests, HomeScreen.joinRequestsKey),
  _tile('Payment methods on the home', Permission.seePaymentMethods, HomeScreen.paymentMethodsKey),
  (name: 'Rename project in More info', permission: Permission.editProject, arrange: _nothing, steps: [..._on(HomeScreen.projectInfoKey), _tapKey(ProjectInfoScreen.nameMenuKey)], control: _key(ProjectInfoScreen.renameKey)),
  (name: 'The description in More info', permission: Permission.editProject, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.saveDescriptionKey)),
  (name: 'Add unit in More info', permission: Permission.addUnits, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.addUnitKey)),
  (
    name: 'A unit\'s Rename, in its ⋮',
    permission: Permission.editUnits,
    arrange: _nothing,
    steps: [..._on(HomeScreen.projectInfoKey), _tapKey(ProjectInfoScreen.unitMenuKey('$_project-unit-0'))],
    control: _key(ProjectInfoScreen.renameUnitKey),
  ),
  (
    name: 'A unit\'s Delete, in its ⋮ (redix-api #208 R6)',
    permission: Permission.deleteUnits,
    arrange: _nothing,
    steps: [..._on(HomeScreen.projectInfoKey), _tapKey(ProjectInfoScreen.unitMenuKey('$_project-unit-0'))],
    control: _key(ProjectInfoScreen.unitRowKey('$_project-unit-0').delete),
  ),
  (name: 'Close project in More info', permission: Permission.closeProject, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.closeKey)),
  (name: '«تصدير الجداول» in More info (UC-073)', permission: Permission.exportProjectFile, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.exportTablesKey)),
  (name: '«استيراد ملف» in More info (UC-073)', permission: Permission.importProjectFile, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.importFileKey)),
  (name: '«أرشفة المشروع» in More info (UC-073)', permission: Permission.archiveProject, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.archiveKey)),
  (name: '«استرجاع المشروع» in More info (UC-073)', permission: Permission.retrieveProject, arrange: _nothing, steps: _on(HomeScreen.projectInfoKey), control: _key(ProjectInfoScreen.retrieveKey)),
  (name: 'Add a document', permission: Permission.addDocuments, arrange: _nothing, steps: _on(HomeScreen.documentsKey), control: _key(DocumentsScreen.addKey)),
  (
    name: 'A document\'s Delete, in its ⋮ (redix-api #208 R6)',
    permission: Permission.deleteDocuments,
    arrange: _aDocument,
    steps: [..._on(HomeScreen.documentsKey), _tapKey(DocumentsScreen.menuKey('permit'))],
    control: _key(DocumentsScreen.documentKey('permit').delete),
  ),
  (name: 'Add an account', permission: Permission.addAccounts, arrange: _nothing, steps: _on(HomeScreen.accountsKey), control: _key(AccountsScreen.addKey)),
  (name: 'Account history', permission: Permission.seeAccountHistory, arrange: _nothing, steps: _on(HomeScreen.accountsKey), control: _key(AccountsScreen.historyKey)),
  (
    name: 'An account\'s Edit, in its ⋮',
    permission: Permission.editAccounts,
    arrange: _anAccount,
    steps: [..._on(HomeScreen.accountsKey), (tester, api, capture) => _tapKey(AccountsScreen.menuKey(_first(api.accounts[_project])))(tester, api, capture)],
    control: _key(AccountsScreen.editKey),
  ),
  (
    name: 'An account\'s Disable, in its ⋮',
    permission: Permission.disableAccounts,
    arrange: _anAccount,
    steps: [..._on(HomeScreen.accountsKey), (tester, api, capture) => _tapKey(AccountsScreen.menuKey(_first(api.accounts[_project])))(tester, api, capture)],
    control: _key(AccountsScreen.disableKey),
  ),
  (
    name: 'An account\'s Delete, in its ⋮',
    permission: Permission.deleteAccounts,
    arrange: _anAccount,
    steps: [..._on(HomeScreen.accountsKey), (tester, api, capture) => _tapKey(AccountsScreen.menuKey(_first(api.accounts[_project])))(tester, api, capture)],
    control: _key(AccountsScreen.deleteKey),
  ),
  (name: 'تحديث on Accounts (redix-app #89)', permission: Permission.reconcileAccounts, arrange: _anAccount, steps: _on(HomeScreen.accountsKey), control: _key(AccountsScreen.updateKey)),
  (
    name: 'Transfer on Accounts (redix-app #89, D1)',
    permission: Permission.transferMoney,
    arrange: (api) => api
      ..addAccount(_project, 'البنك')
      ..addAccount(_project, 'كاش'),
    steps: _on(HomeScreen.accountsKey),
    control: _key(AccountsScreen.transferKey),
  ),
  (name: 'Add a supplier', permission: Permission.addSupplier, arrange: _nothing, steps: _on(HomeScreen.suppliersKey), control: _key(SuppliersScreen.addKey)),
  (
    name: 'Quick add in the supplier picker',
    permission: Permission.addSupplier,
    arrange: _aCategoryWithAnItem,
    steps: [..._onATable, _tapKey(AddEntryKeys.supplierKey)],
    control: _key(SupplierPicker.quickAddKey),
  ),
  (
    name: 'A supplier\'s Edit, in its ⋮',
    permission: Permission.editSuppliers,
    arrange: _aSupplier,
    steps: [..._on(HomeScreen.suppliersKey), (tester, api, capture) => _tapKey(SuppliersScreen.menuKey(_first(api.suppliers[_project])))(tester, api, capture)],
    control: _key(SuppliersScreen.editKey),
  ),
  (
    name: 'A supplier\'s Disable, in its ⋮',
    permission: Permission.disableSuppliers,
    arrange: _aSupplier,
    steps: [..._on(HomeScreen.suppliersKey), (tester, api, capture) => _tapKey(SuppliersScreen.menuKey(_first(api.suppliers[_project])))(tester, api, capture)],
    control: _key(SuppliersScreen.disableKey),
  ),
  (name: 'Add a contract', permission: Permission.addContracts, arrange: _nothing, steps: _on(HomeScreen.contractsKey), control: _key(ContractsScreen.addKey)),
  (
    name: 'A contract\'s Add document',
    permission: Permission.attachContractDocuments,
    arrange: _nothing,
    steps: [..._on(HomeScreen.contractsKey), _tapKey(ContractsScreen.addKey)],
    control: _key(ContractsScreen.addDocumentKey),
  ),
  (
    name: 'A contract\'s Edit, in its ⋮',
    permission: Permission.editContracts,
    arrange: _aContract,
    steps: [..._on(HomeScreen.contractsKey), (tester, api, capture) => _tapKey(ContractsScreen.menuKey(_first(api.contracts[_project])))(tester, api, capture)],
    control: _key(ContractsScreen.editKey),
  ),
  (
    name: 'A contract\'s Disable, in its ⋮',
    permission: Permission.disableContracts,
    arrange: _aContract,
    steps: [..._on(HomeScreen.contractsKey), (tester, api, capture) => _tapKey(ContractsScreen.menuKey(_first(api.contracts[_project])))(tester, api, capture)],
    control: _key(ContractsScreen.disableKey),
  ),
  (
    name: 'A contract that opens its own table',
    permission: Permission.seeContractReports,
    arrange: _aContract,
    steps: _on(HomeScreen.contractsKey),
    control: (api) => find.byKey(ContractsScreen.nameKey(_first(api.contracts[_project])).body),
  ),
  (
    name: 'A contract\'s working files, in its ⋮ on Contracts',
    permission: Permission.downloadReports,
    arrange: _aContract,
    steps: [..._on(HomeScreen.contractsKey), (tester, api, capture) => _tapKey(ContractsScreen.menuKey(_first(api.contracts[_project])))(tester, api, capture)],
    control: _key(ContractsScreen.fileKey(ReportFileKind.pdf)),
  ),
  (
    name: 'A periodic report\'s working files',
    permission: Permission.downloadReports,
    arrange: (api) => api
      ..periodicRows.add({'number': 1, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 140})
      ..periodicAnswer = issuedReport(),
    steps: [..._on(HomeScreen.reportsKey), _tapKey(ReportsScreen.periodicKey(1))],
    control: _key(ReportFileButtons.buttonKey('report-1', ReportFileKind.pdf)),
  ),
  (
    name: 'An item report\'s working files',
    permission: Permission.downloadReports,
    arrange: (api) => api.summaryAnswer = _summaryWithAnItem,
    steps: [..._on((id) => HomeScreen.itemReportsKey(id, SummarySide.expenses)), _tapKey(ItemReportsScreen.categoryKey('category-1')), _tapKey(ItemReportsScreen.itemKey('item-1'))],
    control: _key(ReportFileButtons.buttonKey('البلاط', ReportFileKind.pdf)),
  ),
  (
    name: 'An item\'s row in المصروفات, opening its report',
    permission: Permission.seeItemReports,
    arrange: (api) => api.summaryAnswer = _summaryWithAnItem,
    steps: [..._on((id) => HomeScreen.itemReportsKey(id, SummarySide.expenses)), _tapKey(ItemReportsScreen.categoryKey('category-1'))],
    control: _key(ItemReportsScreen.itemKey('item-1')),
  ),
  (
    name: 'The VAT statement\'s working files',
    permission: Permission.downloadVatStatement,
    arrange: (api) => api.vatAnswer = vatStatementOf([1]),
    steps: [_openProject, (tester, api, capture) => openFromTheHome(tester, api, VatStatementScreen.pathOf(_project))],
    control: _key(ReportFileButtons.buttonKey(VatStatementScreen.fileNameOf(quarterOf(riyadhToday())), ReportFileKind.excel)),
  ),
  (name: 'Issue a periodic report', permission: Permission.generateReports, arrange: _nothing, steps: _on(HomeScreen.reportsKey), control: _key(ReportsScreen.issueKey)),
  (name: 'Approve on Approvals', permission: Permission.approveEntries, arrange: (api) => api.addPending(), steps: _on(HomeScreen.approvalsKey), control: _key(ApprovalsScreen.approveKey('entry-0'))),
  (name: 'Reject on Approvals', permission: Permission.rejectEntries, arrange: (api) => api.addPending(), steps: _on(HomeScreen.approvalsKey), control: _key(ApprovalsScreen.rejectKey('entry-0'))),
  (name: 'Approval history', permission: Permission.seeApprovalHistory, arrange: _nothing, steps: _on(HomeScreen.approvalsKey), control: _key(ApprovalsScreen.historyKey)),
  (name: 'Approve on an opened entry', permission: Permission.approveEntries, arrange: (api) => api.addEntry(), steps: _openEntry, control: _key(AddEntryKeys.approveKey)),
  (name: 'Send on one\'s own draft', permission: Permission.sendEntries, arrange: (api) => api.addEntry(status: 'draft'), steps: _openEntry, control: _key(AddEntryKeys.sendDraftKey)),
  (name: 'Remove on one\'s own draft', permission: Permission.deleteEntries, arrange: (api) => api.addEntry(status: 'draft'), steps: _openEntry, control: _key(AddEntryKeys.removeKey)),
  // A draft is its author's alone until it is sent (BR-42), so handling others' entries reaches theirs once they wait.
  (name: 'Remove on someone else\'s waiting entry', permission: Permission.manageAnyEntry, arrange: (api) => api.addEntry(isMine: false), steps: _openEntry, control: _key(AddEntryKeys.removeKey)),
  (
    name: 'Remove on an approved entry (redix-api #119)',
    permission: Permission.removeApprovedEntries,
    arrange: (api) => api.addEntry(status: 'approved'),
    steps: _openEntry,
    control: _key(AddEntryKeys.removeKey),
  ),
  (name: 'The camera in إضافة قيد', permission: Permission.attachInvoices, arrange: _aCategoryWithAnItem, steps: _onATable, control: _key(AddEntryKeys.cameraKey)),
  (name: 'Add a payment method', permission: Permission.addPaymentMethods, arrange: _nothing, steps: _on(HomeScreen.paymentMethodsKey), control: _key(PaymentMethodsScreen.addKey)),
  (
    name: 'A payment method\'s Rename, in its ⋮',
    permission: Permission.editPaymentMethods,
    arrange: _aPaymentMethod,
    steps: [..._on(HomeScreen.paymentMethodsKey), (tester, api, capture) => _tapKey(PaymentMethodsScreen.menuKey(_first(api.paymentMethods[_project])))(tester, api, capture)],
    control: _key(PaymentMethodsScreen.renameKey),
  ),
  (
    name: 'A payment method\'s Disable, in its ⋮',
    permission: Permission.disablePaymentMethods,
    arrange: _aPaymentMethod,
    steps: [..._on(HomeScreen.paymentMethodsKey), (tester, api, capture) => _tapKey(PaymentMethodsScreen.menuKey(_first(api.paymentMethods[_project])))(tester, api, capture)],
    control: _key(PaymentMethodsScreen.disableKey),
  ),
  (
    name: 'A payment method\'s Delete, in its ⋮ (redix-api #208 R6)',
    permission: Permission.deletePaymentMethods,
    arrange: _aPaymentMethod,
    steps: [..._on(HomeScreen.paymentMethodsKey), (tester, api, capture) => _tapKey(PaymentMethodsScreen.menuKey(_first(api.paymentMethods[_project])))(tester, api, capture)],
    control: (api) => find.byKey(PaymentMethodsScreen.rowKey(_first(api.paymentMethods[_project])).delete),
  ),
  (name: 'New user on Users', permission: Permission.addUsers, arrange: _aPerson, steps: _on(HomeScreen.usersKey), control: _key(UsersScreen.newUserKey)),
  (name: 'Someone\'s Edit, in their ⋮', permission: Permission.editUsers, arrange: _aPerson, steps: [..._on(HomeScreen.usersKey), _tapKey(UsersScreen.menuKey(_person))], control: _key(UsersScreen.editKey)),
  (name: 'Someone\'s Disable, in their ⋮', permission: Permission.disableUsers, arrange: _aPerson, steps: [..._on(HomeScreen.usersKey), _tapKey(UsersScreen.menuKey(_person))], control: _key(UsersScreen.disableKey)),
  (
    name: 'A permission\'s tick on someone\'s Permissions',
    permission: Permission.grantPermissions,
    arrange: _aPerson,
    steps: _openPermissions,
    control: _key(UserPermissionsScreen.permissionKey(Permission.transferMoney).body),
  ),
  (
    name: '«قراءة المشروع»\'s tick on someone\'s Permissions, which takes them out of the project (findings row 669)',
    permission: Permission.removeUsers,
    arrange: _aPerson,
    steps: _openPermissions,
    control: _key(UserPermissionsScreen.permissionKey(Permission.readProject).body),
  ),
  (
    name: 'A table\'s tick on someone\'s Permissions (redix-api #208 D6)',
    permission: Permission.tickTables,
    arrange: _aPerson,
    steps: [..._openPermissions, (tester, api, capture) => tester.scrollUntilVisible(_khaledTick(api), 500)],
    control: _khaledTick,
  ),
  (name: 'The role name of a new person', permission: Permission.nameRoles, arrange: _aPerson, steps: [..._on(HomeScreen.usersKey), _tapKey(UsersScreen.newUserKey)], control: _key(NewUserScreen.roleNameKey)),
  (
    name: 'Approve on «طلبات الصلاحيات»',
    permission: Permission.approvePermissionRequests,
    arrange: (api) => api.waitingPermissionRequests.add(FakeApi.permissionRequestRow()),
    steps: _on(HomeScreen.permissionRequestsKey),
    control: _key(PermissionRequestsScreen.approveKey('request-0')),
  ),
  (
    name: 'Reject on «طلبات الصلاحيات»',
    permission: Permission.rejectPermissionRequests,
    arrange: (api) => api.waitingPermissionRequests.add(FakeApi.permissionRequestRow()),
    steps: _on(HomeScreen.permissionRequestsKey),
    control: _key(PermissionRequestsScreen.rejectKey('request-0')),
  ),
  (name: 'Approve on «طلبات الانضمام»', permission: Permission.approveJoinRequests, arrange: _aJoiner, steps: _on(HomeScreen.joinRequestsKey), control: _key(JoinRequestsScreen.approveKey('joiner-0'))),
  (name: 'Reject on «طلبات الانضمام»', permission: Permission.rejectJoinRequests, arrange: _aJoiner, steps: _on(HomeScreen.joinRequestsKey), control: _key(JoinRequestsScreen.rejectKey('joiner-0'))),
];

/// The tick of [_aPerson]'s table خالد.
Finder _khaledTick(FakeApi api) => find.byKey(TableTicks.tableKey(_first(api.tablesOf(_project, _first(api.categories[_project])))).body);

void _aJoiner(FakeApi api) => api.joinRequestRows.add({'id': 'joiner-0', 'displayName': 'سارة', 'email': 'sara@example.com', 'mobile': '0500000000', 'askedAt': '2026-12-08T10:00:00Z'});

/// What only whoever holds the permission is shown: a gesture, a notice, or what they may record into, never a control (redix-api #208 R1, R6).
final List<Gate> _appearances = [
  (
    name: 'What waits on the summary',
    permission: Permission.seeApprovals,
    arrange: (api) => api.summaryAnswer = {...api.summaryAnswer, 'waiting': waiting(expensesCount: 2, expensesAmount: 200)},
    steps: [_openProject],
    control: _key(SummaryCard.pendingKey),
  ),
  (name: 'The summary\'s totals', permission: Permission.seeSummary, arrange: _nothing, steps: [_openProject], control: _key(SummaryCard.expensesKey)),
  (name: 'The swipe that deletes one\'s own draft', permission: Permission.deleteEntries, arrange: (api) => api.addEntry(status: 'draft'), steps: _on(HomeScreen.searchEntriesKey), control: _key(EntriesScreen.rowKey('entry-0').swipe)),
  (
    name: 'تراجع after an approved entry is swiped away (redix-api #208 R5)',
    permission: Permission.restoreEntries,
    arrange: (api) => api.addEntry(status: 'approved'),
    steps: [..._on(HomeScreen.searchEntriesKey), (tester, api, capture) => swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'))],
    control: _key(messageKeyOf('swipe.removed').icon),
  ),
  (
    name: 'A revenue item in Add entry\'s table list',
    permission: Permission.recordRevenue,
    arrange: (api) => api.addItem(api.addCategory(_project, 'الإيرادات', side: Side.revenue), 'إيرادات أخرى', side: Side.revenue),
    steps: [..._on(HomeScreen.addEntryKey), _tapKey(AddEntryKeys.tableKey)],
    control: _key(TablePicker.categoryKey('الإيرادات')),
  ),
  (
    name: 'A partner\'s table of رأس المال in Add entry\'s table list (redix-api #226 D9)',
    permission: Permission.recordPartnersEquity,
    arrange: (api) => api.addCapital(_project, ['خالد']),
    steps: [..._on(HomeScreen.addEntryKey), _tapKey(AddEntryKeys.tableKey)],
    control: (api) => find.byKey(TablePicker.optionKey(FakeApi.tableIdsOf(api.categories[_project]!.expand((line) => line['items']! as List<Map<String, Object>>).singleWhere((item) => item['builtIn'] == 'capital')).last)),
  ),
  (name: 'A shared file as a new expense', permission: Permission.recordEntries, arrange: _nothing, steps: [_shareAPicture], control: _key(ShareScreen.newEntryKey)),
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

  List<String> without(Permission permission) => [for (final name in _every) if (name != permission.name) name];

  test('findings row 134, redix-api #208: every permission the app reads has a gate here; readProject is membership itself, chargeAnyAccount only widens the accounts '
      'offered, seeOthersEntries only narrows the entries listed, approveSuppliers only says whether a quick-added supplier '
      'waits, and the structure\'s, a contract\'s Delete\'s and describeEntries\' controls are the web\'s alone', () {
    final web = {for (final permission in Permission.values) if (permission.group == PermissionGroup.structure) permission, Permission.deleteContracts, Permission.describeEntries};
    expect({for (final gate in [..._gates, ..._appearances]) gate.permission},
        Permission.values.toSet().difference({Permission.readProject, Permission.chargeAnyAccount, Permission.seeOthersEntries, Permission.approveSuppliers, ...web}));
  });

  for (final gate in _gates) {
    testWidgets('redix-api #208 R1: ${gate.name} works for whoever holds ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, _every);

      expect(gate.control(api), findsWidgets);
      expect(gate.control(api).evaluate().every((element) => works(element.widget)), isTrue);
    });

    testWidgets('redix-api #208 R1: ${gate.name} shows gray without ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, without(gate.permission));

      expect(gate.control(api), findsWidgets);
      expect(gate.control(api).evaluate().any((element) => works(element.widget)), isFalse);
    });
  }

  for (final gate in _appearances) {
    testWidgets('FR-03: ${gate.name} shows to whoever holds ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, _every);

      expect(gate.control(api), findsWidgets);
    });

    testWidgets('FR-03: ${gate.name} is not shown without ${gate.permission.name}', (tester) async {
      final api = await open(tester, gate, without(gate.permission));

      expect(gate.control(api), findsNothing);
    });
  }
}

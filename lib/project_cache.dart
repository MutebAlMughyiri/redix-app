// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'documents/documents.dart';
import 'accounts/accounts.dart';
import 'accounts/offered_accounts.dart';
import 'accounts/reconciliation.dart';
import 'attachments/attachments.dart';
import 'auth/session.dart';
import 'contracts/contract_standings.dart';
import 'contracts/contracts.dart';
import 'history/project_history.dart';
import 'approvals/approvals.dart';
import 'approvals/approval_history.dart';
import 'entries/entry_recording.dart';
import 'entries/entry_tables.dart';
import 'entries/newest_entries.dart';
import 'entries/opened_entry.dart';
import 'offline/outbox.dart';
import 'projects/members.dart';
import 'reports/summary.dart';
import 'reports/waiting_figures.dart';
import 'reports/periodic_reports.dart';
import 'settings/payment_methods.dart';
import 'structure/category.dart';
import 'structure/offered_items.dart';
import 'structure/project_columns.dart';
import 'suppliers/suppliers.dart';
import 'users/table_ticks.dart';
import 'users/users.dart';
import 'config/local_config.dart';
import 'accounts/account_history.dart';
import 'users/permission_requests.dart';
import 'users/joiners.dart';
import 'entries/searched_entries.dart';

/// Each project's owners the screens read, by the project's id: made the first time a screen asks for them, then kept while the app runs, so every screen of a
/// project reads one list, one figure and one recording of it, and one changed reaches every screen showing it (redix-api #230 B3).
class ProjectCache {
  /// The owners of each project, reached through [_session]; an entry is recorded through [_outbox] while offline, and a list reads its page size from [_localConfig].
  ProjectCache(this._session, this._outbox, this._localConfig);

  final Session _session;
  final Outbox _outbox;
  final LocalConfig _localConfig;

  /// The people of a project, and the one way to change them.
  late final usersOf = _kept((projectId) => Users(_session, projectId));

  /// The permission requests waiting in a project (redix-api #112 R3).
  late final permissionRequestsOf = _kept((projectId) => PermissionRequests(_session, projectId));

  /// The signed-in person's latest permission request in a project (redix-api #112 R1).
  late final myPermissionRequestOf = _kept((projectId) => MyPermissionRequest(_session, projectId));

  /// The join requests waiting in a project.
  late final joinersOf = _kept((projectId) => Joiners(_session, projectId));

  /// A project's columns, which every table and Add entry follow (UC-013, redix-api #196).
  late final columnsOf = _kept((projectId) => ProjectColumns(_session, projectId));

  /// A project's payment methods (UC-014), and the one way to change them.
  late final paymentMethodsOf = _kept((projectId) => PaymentMethods(_session, projectId));

  /// The payment methods an entry of a project may be paid by.
  late final offeredPaymentMethodsOf = _kept((projectId) => PaymentMethods.offered(_session, projectId));

  /// A project's accounts and cash custodies (UC-015), and the one way to change them.
  late final accountsOf = _kept((projectId) => Accounts(_session, projectId));

  /// A project's accounts against its books (UC-041).
  late final reconciliationsOf = _kept((projectId) => Reconciliations(_session, projectId));

  /// A project's account history, a page at a time.
  late final historyOf = _kept((projectId) => AccountHistory(_session, projectId));

  /// A project's approval history, a page at a time.
  late final approvalHistoryOf = _kept((projectId) => ApprovalHistory(_session, projectId));

  /// A project's history of changes, a page at a time (redix-api #86).
  late final projectHistoryOf = _kept((projectId) => ProjectHistory(_session, projectId));

  /// A project's summary (UC-049).
  late final summaryOf = _kept((projectId) => Summary(_session, projectId));

  /// What waits for approval in a project, as its home's card says it.
  late final waitingOf = _kept((projectId) => Waiting(_session, projectId));

  /// The active people of a project, for choosing who holds something in it.
  late final membersOf = _kept((projectId) => Members(_session, projectId));

  /// A project's tables, as a person's permissions tick them (redix-api #106).
  late final projectTablesOf = _kept((projectId) => ProjectTables(_session, projectId));

  /// A project's supplier register (UC-017), and the one way to change it.
  late final suppliersOf = _kept((projectId) => Suppliers(_session, projectId));

  /// A project's contracts (UC-020), and the one way to change them.
  late final contractsOf = _kept((projectId) => Contracts(_session, projectId));

  /// The contracts the signed-in user sees in a project, for Add entry's figures.
  late final contractStandingsOf = _kept((projectId) => ContractStandings(_session, projectId));

  /// The way to keep a project's files on the API (UC-021).
  late final attachmentsOf = _kept((projectId) => Attachments(_session, projectId));

  /// The way a project's entries are recorded, waiting in the outbox while offline (redix-api #110).
  late final recordingOf = _kept((projectId) => EntryRecording(_session, projectId, _outbox));

  /// A project's newest entries, on its home.
  late final newestEntriesOf = _kept((projectId) => NewestEntries(_session, projectId, _localConfig));

  /// A project's entries as the Entries screen searches them (redix-app #104).
  late final searchedEntriesOf = _kept((projectId) => SearchedEntries(_session, projectId, _localConfig));

  /// A project's entries a shared file can go on (redix-app #115).
  late final shareEntriesOf = _kept((projectId) => SearchedEntries(_session, projectId, _localConfig, attachable: true));

  /// The entry a link opens in a project, read by its id (findings row 201).
  late final openedEntryOf = _kept((projectId) => OpenedEntry(_session, projectId));

  /// What waits for a decision in a project (UC-031, UC-032).
  late final approvalsOf = _kept((projectId) => Approvals(_session, projectId));

  /// What the signed-in user's entry may be paid from in a project.
  late final offeredAccountsOf = _kept((projectId) => OfferedAccounts(_session, projectId));

  /// The accounts revenue may come into in a project.
  late final revenueAccountsOf = _kept((projectId) => OfferedAccounts.forRevenue(_session, projectId));

  /// A project's periodic reports (UC-053), and the way to issue the next.
  late final periodicReportsOf = _kept((projectId) => PeriodicReports(_session, projectId));

  /// What a project's next report takes.
  late final nextReportOf = _kept((projectId) => NextReport(_session, projectId));

  /// A project's documents (UC-064).
  late final documentsOf = _kept((projectId) => Documents(_session, projectId));

  /// Every table an entry of a project may go into (redix-api #110).
  late final entryTablesOf = _kept((projectId) => EntryTables(_session, projectId));

  /// A project's expense items, which a contract is for.
  late final expenseItemsOf = _kept((projectId) => OfferedItems(_session, projectId, Side.expenses));
}

/// What [make] builds for a key, a project's id or a route, built the first time it is asked for and then kept.
T Function(String) _kept<T>(T Function(String key) make) {
  final built = <String, T>{};
  return (key) => built.putIfAbsent(key, () => make(key));
}

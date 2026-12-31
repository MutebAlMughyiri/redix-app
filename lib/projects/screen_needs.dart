// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../accounts/account_history_screen.dart';
import '../accounts/accounts_screen.dart';
import '../accounts/reconcile_screen.dart';
import '../approvals/approval_history_screen.dart';
import '../approvals/approvals_screen.dart';
import '../auth/permission.dart';
import '../contracts/contracts_screen.dart';
import '../documents/documents_screen.dart';
import '../entries/add_entry_screen.dart';
import '../history/project_history_screen.dart';
import '../home/home_screen.dart';
import '../reports/item_report_screen.dart';
import '../reports/item_reports_screen.dart';
import '../reports/periodic_report_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/summary_side.dart';
import '../reports/vat_statement_screen.dart';
import '../payment_methods/payment_methods_screen.dart';
import '../structure/built_in.dart';
import '../suppliers/suppliers_screen.dart';
import '../join_requests/join_request_screen.dart';
import '../join_requests/join_requests_screen.dart';
import '../users/new_user_screen.dart';
import '../users/permission_requests_screen.dart';
import '../users/user_permissions_screen.dart';
import '../users/users_screen.dart';

/// The permissions the project's screen at the route [path] asks, any one of them opening it, as the web's tabs ask them (redix-api #208 D15); none for a screen
/// every member opens. Add entry asks one of recording entries, revenue and the partners' equity unless [isEditing], the item reports the [side]'s permission, and
/// the report of a [builtIn] item seeing what it holds: the revenue for المبيعات, the partners' equity for the other two, as the web's sales, capital and
/// distributions tabs ask it (redix-api #226 D9, #229 D1). The one
/// map the route guard and the settings card both read (redix-api #225 row 641).
List<Permission> screenNeeds(String path, {bool isEditing = false, SummarySide side = SummarySide.expenses, BuiltIn builtIn = BuiltIn.none}) => switch (path) {
  const ('${HomeScreen.path}/${AddEntryScreen.path}') when !isEditing => const [Permission.recordEntries, Permission.recordRevenue, Permission.recordPartnersEquity],
  ApprovalsScreen.path => const [Permission.seeApprovals],
  ApprovalHistoryScreen.path => const [Permission.seeApprovalHistory],
  AccountsScreen.path => const [Permission.seeAccounts],
  AccountHistoryScreen.path => const [Permission.seeAccountHistory],
  ReconcileScreen.path => const [Permission.reconcileAccounts],
  SuppliersScreen.path => const [Permission.seeSuppliers],
  ContractsScreen.path => const [Permission.seeContracts],
  ReportsScreen.path || PeriodicReportScreen.path => const [Permission.seeReports],
  ItemReportsScreen.path => [if (side == SummarySide.revenue) Permission.seeRevenue else Permission.seeExpenses],
  ItemReportScreen.path when builtIn == BuiltIn.sales => const [Permission.seeRevenue],
  ItemReportScreen.path when builtIn != BuiltIn.none => const [Permission.seePartnersEquity],
  ItemReportScreen.path => const [Permission.seeItemReports, Permission.seeContractReports],
  VatStatementScreen.path => const [Permission.seeVat],
  ProjectHistoryScreen.path => const [Permission.seeProjectHistory],
  UsersScreen.path || UserPermissionsScreen.path => const [Permission.seeUsers],
  NewUserScreen.path => const [Permission.addUsers],
  PermissionRequestsScreen.path => const [Permission.seePermissionRequests],
  JoinRequestsScreen.path || JoinRequestScreen.path => const [Permission.seeJoinRequests],
  PaymentMethodsScreen.path => const [Permission.seePaymentMethods],
  DocumentsScreen.path => const [Permission.seeDocuments],
  _ => const [],
};

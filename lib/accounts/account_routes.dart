// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import '../payment_methods/payment_methods_screen.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../route_parts.dart';
import 'accounts_screen.dart';
import 'reconcile_screen.dart';

/// The routes of a project's money: its accounts, their reconciliation, and the payment methods paying from them.
class AccountRoutes {
  /// The routes of the money of the projects in [projects], each project's owners in [cache].
  AccountRoutes({required this._projects, required this._cache});

  final Projects _projects;
  final ProjectCache _cache;

  /// Every route of a project's money.
  List<GoRoute> get routes => [
    GoRoute(
      path: PaymentMethodsScreen.path,
      builder: (context, state) => PaymentMethodsScreen(project: state.projectIn(_projects), paymentMethods: _cache.paymentMethodsOf(state.projectId), accounts: _cache.accountsOf(state.projectId)),
    ),
    GoRoute(
      path: AccountsScreen.path,
      builder: (context, state) => AccountsScreen(
        project: state.projectIn(_projects),
        accounts: _cache.accountsOf(state.projectId),
        reconciliations: _cache.reconciliationsOf(state.projectId),
        members: _cache.membersOf(state.projectId),
      ),
    ),
    GoRoute(
      path: ReconcileScreen.path,
      builder: (context, state) => ReconcileScreen(project: state.projectIn(_projects), reconciliations: _cache.reconciliationsOf(state.projectId)),
    ),
  ];
}

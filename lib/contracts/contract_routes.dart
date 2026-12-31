// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import '../attachments/phone_files.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../reports/report_files.dart';
import '../route_parts.dart';
import '../suppliers/suppliers_screen.dart';
import 'contracts_screen.dart';

/// The routes of a project's suppliers and the contracts made with them.
class ContractRoutes {
  /// The routes of the suppliers and contracts of the projects in [projects], each project's owners in [cache], their files reached through [capture]
  /// and kept through [reportFiles].
  ContractRoutes({required this._capture, required this._projects, required this._cache, required this._reportFiles});

  final PhoneFiles _capture;
  final Projects _projects;
  final ProjectCache _cache;
  final ReportFiles _reportFiles;

  /// Every route of the suppliers and their contracts.
  List<GoRoute> get routes => [
    GoRoute(
      path: SuppliersScreen.path,
      builder: (context, state) => SuppliersScreen(
        project: state.projectIn(_projects),
        suppliers: _cache.suppliersOf(state.projectId),
      ),
    ),
    GoRoute(
      path: ContractsScreen.path,
      builder: (context, state) => ContractsScreen(
        project: state.projectIn(_projects),
        contracts: _cache.contractsOf(state.projectId),
        items: _cache.expenseItemsOf(state.projectId),
        attachments: _cache.attachmentsOf(state.projectId),
        capture: _capture,
        files: _reportFiles,
      ),
    ),
  ];
}

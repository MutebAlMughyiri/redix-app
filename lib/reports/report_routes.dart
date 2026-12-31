// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/session.dart';
import '../projects/project_cache.dart';
import '../projects/projects.dart';
import '../route_parts.dart';
import 'item_report.dart';
import 'item_report_screen.dart';
import 'item_reports_screen.dart';
import 'periodic_report_screen.dart';
import 'periodic_reports.dart';
import 'report_files.dart';
import 'reports_screen.dart';
import 'summary_side.dart';
import 'vat_statement.dart';
import 'vat_statement_screen.dart';

/// The reports' routes: the list of reports, a side's items, a periodic report, an item's or a contract's report, and the VAT statement.
class ReportRoutes {
  /// The routes of the reports of the projects in [projects], read as [session], each project's owners in [cache], their files kept and shared
  /// through [reportFiles].
  ReportRoutes({required this._session, required this._projects, required this._cache, required this._reportFiles});

  final Session _session;
  final Projects _projects;
  final ProjectCache _cache;
  final ReportFiles _reportFiles;

  /// Every report route.
  List<GoRoute> get routes => [
    GoRoute(
      path: ReportsScreen.path,
      builder: (context, state) => ReportsScreen(
        project: state.projectIn(_projects),
        periodicReports: _cache.periodicReportsOf(state.projectId),
        nextReport: _cache.nextReportOf(state.projectId),
      ),
    ),
    GoRoute(
      path: ItemReportsScreen.path,
      builder: (context, state) => ItemReportsScreen(
        project: state.projectIn(_projects),
        summary: _cache.summaryOf(state.projectId),
        side: SummarySide.values.firstWhere((side) => side.name == state.part('side'), orElse: () => SummarySide.expenses),
        tables: _cache.entryTablesOf(state.projectId),
      ),
    ),
    GoRoute(
      path: PeriodicReportScreen.path,
      builder: (context, state) => PeriodicReportScreen(
        project: state.projectIn(_projects),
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
        project: state.projectIn(_projects),
        openStatement: () => VatStatement(_session, state.projectId),
        files: _reportFiles,
      ),
    ),
  ];

  /// The report at the route's own address, an item's or one contract's, whose API address is the same (the owner, 12 Nov 2026).
  ItemReportScreen _itemReportScreen(BuildContext context, GoRouterState state) => ItemReportScreen(
    project: state.projectIn(_projects),
    address: state.uri.path,
    openReport: () => ItemReport(_session, state.uri.path),
    files: _reportFiles,
    tables: _cache.entryTablesOf(state.projectId),
    contractId: state.part('contractId'),
  );
}

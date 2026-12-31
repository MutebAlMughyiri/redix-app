// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../accounts/reconciliation.dart';
import '../api/api_object.dart';
import '../auth/session.dart';
import '../format/date_format.dart';
import '../api/paged_list.dart';
import 'waiting_figures.dart';

/// A periodic report issued.
class PeriodicReportRow {
  /// A row as the API answers it.
  PeriodicReportRow.fromJson(Map<String, dynamic> json) : number = json['number'] as int, issuedAt = momentOf(json['issuedAt'] as String);

  /// Its number.
  final int number;

  /// When it was issued.
  final DateTime issuedAt;
}

/// A project's periodic reports, newest first (UC-053), and the way to issue the next.
class PeriodicReports extends PagedList<PeriodicReportRow> {
  /// The reports of the project [projectId], seen through [session].
  PeriodicReports(Session session, this.projectId) : super(session, '/projects/$projectId/periodic-reports', 'reports', PeriodicReportRow.fromJson, (report) => '${report.number}');

  /// The project.
  final String projectId;

  /// Issues the next report, numbered [number] as Issue showed it, so a second press after a lost answer issues it once (findings row 685). Returns an empty
  /// string once issued, otherwise the word key of the refusal.
  Future<String> issue(int number) => change('/projects/$projectId/periodic-reports?number=$number', {});
}

/// What the next report takes: its number, and what waits for approval, which it shows as two lines.
class NextReportFigures {
  /// The figures as the API answers them.
  NextReportFigures.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int,
      waiting = WaitingFigures.fromJson(json['waiting'] as Map<String, dynamic>),
      reconciliation = ReconciliationFigures.fromJson(json['reconciliation'] as Map<String, dynamic>);

  /// Nothing yet.
  NextReportFigures.none() : number = 1, waiting = const WaitingFigures.none(), reconciliation = ReconciliationFigures.none();

  /// Its number.
  final int number;

  /// What waits for approval.
  final WaitingFigures waiting;

  /// The latest check of the accounts, whose actual balances the report will carry.
  final ReconciliationFigures reconciliation;
}

/// What a project's next report takes.
class NextReport extends ApiObject<NextReportFigures> {
  /// The next report of the project [projectId], seen through [session].
  NextReport(Session session, String projectId) : super(session, '/projects/$projectId/periodic-reports/next', 'reports', (json) => NextReportFigures.fromJson(json! as Map<String, dynamic>), NextReportFigures.none());
}

/// A label and an amount of a report.
class ReportLine {
  /// The line [label] of [amount].
  const ReportLine(this.label, this.amount);

  /// What it is.
  final String label;

  /// How much.
  final double amount;
}

/// A periodic report as it was issued.
class PeriodicReportFigures {
  /// The report as the API answers it.
  PeriodicReportFigures.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int,
      issuedAt = momentOf(json['issuedAt'] as String),
      accounts = [for (final row in json['accounts'] as List<dynamic>) ReportLine((row as Map<String, dynamic>)['name'] as String, (row['balance'] as num).toDouble())],
      accountsTotal = (json['accountsTotal'] as num).toDouble(),
      previousExpenses = (json['previousExpenses'] as num).toDouble(),
      expenses = (json['expenses'] as num).toDouble(),
      expensesDifference = (json['expensesDifference'] as num).toDouble(),
      revenueCategories = [for (final row in json['revenueCategories'] as List<dynamic>) ReportLine((row as Map<String, dynamic>)['name'] as String, (row['total'] as num).toDouble())],
      revenue = (json['revenue'] as num).toDouble(),
      netCost = (json['netCost'] as num).toDouble(),
      sales = (json['sales'] as num).toDouble(),
      categories = [for (final row in json['categories'] as List<dynamic>) ReportLine((row as Map<String, dynamic>)['name'] as String, (row['total'] as num).toDouble())],
      holdsPartners = (json['partnersCategories'] as List<dynamic>).isNotEmpty,
      capital = (json['capital'] as num).toDouble(),
      netProfit = (json['netProfit'] as num).toDouble(),
      profitPercent = (json['profitPercent'] as num).toDouble(),
      distributions = (json['distributions'] as num).toDouble(),
      surplus = (json['surplus'] as num).toDouble(),
      reconciliationDifference = (json['reconciliationDifference'] as num).toDouble(),
      reconciledAt = momentOf(json['reconciledAt'] as String),
      waiting = WaitingFigures.ofReport(json);

  /// Nothing yet.
  PeriodicReportFigures.none()
    : number = 0,
      issuedAt = DateTime(1),
      accounts = const [],
      accountsTotal = 0,
      previousExpenses = 0,
      expenses = 0,
      expensesDifference = 0,
      revenueCategories = const [],
      revenue = 0,
      netCost = 0,
      sales = 0,
      categories = const [],
      holdsPartners = false,
      capital = 0,
      netProfit = 0,
      profitPercent = 0,
      distributions = 0,
      surplus = 0,
      reconciliationDifference = 0,
      reconciledAt = DateTime(1),
      waiting = const WaitingFigures.none();

  /// Its number.
  final int number;

  /// When it was issued.
  final DateTime issuedAt;

  /// Each account as the approved entries said at the issue (redix-api #227); one issued earlier, as last counted.
  final List<ReportLine> accounts;

  /// Their total.
  final double accountsTotal;

  /// The previous report's expenses.
  final double previousExpenses;

  /// Its expenses.
  final double expenses;

  /// The difference (BR-09).
  final double expensesDifference;

  /// Each line of the revenue side, as the structure orders them, «المبيعات» never among them (redix-api #229 R4).
  final List<ReportLine> revenueCategories;

  /// All revenue.
  final double revenue;

  /// The expenses less the revenue (BR-07, redix-api #229 R5).
  final double netCost;

  /// What the units sold for, «المبيعات» (redix-api #229 D1); 0 in a report issued before.
  final double sales;

  /// Each category's total.
  final List<ReportLine> categories;

  /// Whether it was issued since the partners' equity was built in, and so holds it: one issued earlier reads back as it was (redix-api #226 G9).
  final bool holdsPartners;

  /// What the partners put in, رأس المال.
  final double capital;

  /// The sales less the net cost (redix-api #229 R10).
  final double netProfit;

  /// The net profit as a part of the net cost, 0 while it is 0 (redix-api #229 R11).
  final double profitPercent;

  /// What the partners took out, توزيعات الأرباح, below zero.
  final double distributions;

  /// The surplus.
  final double surplus;

  /// The difference the latest count found, which no entry approved after it moves (redix-api #227).
  final double reconciliationDifference;

  /// When the latest count found it, the year 1 for no count or a report issued before (redix-api #227 D3).
  final DateTime reconciledAt;

  /// Whether a count found [reconciliationDifference] on [reconciledAt].
  bool get wasReconciled => reconciledAt.year > 1;

  /// What waited for approval when it was issued, as the summary's two figures (redix-api findings row 410).
  final WaitingFigures waiting;
}

/// One periodic report, as it was issued.
class PeriodicReport extends ApiObject<PeriodicReportFigures> {
  /// The report [number] of the project [projectId], seen through [session].
  PeriodicReport(Session session, String projectId, int number)
    : super(session, '/projects/$projectId/periodic-reports/$number', 'reports', (json) => PeriodicReportFigures.fromJson(json! as Map<String, dynamic>), PeriodicReportFigures.none());
}

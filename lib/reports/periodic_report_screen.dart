// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../projects/project.dart';
import '../ui/api_object_body.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'periodic_reports.dart';
import 'report_files.dart';
import 'report_file_kind.dart';
import 'report_file_buttons.dart';
import '../ui/amount_line.dart';
import '../format/parts_line.dart';

/// One periodic report as it was issued (UC-053): what everyone may read, and its files for whoever may export them (BR-31).
class PeriodicReportScreen extends StatefulWidget {
  /// The report read through [report], of [project], whose files come through [files].
  const PeriodicReportScreen({super.key, required this.project, required this.openReport, required this.files});

  /// The address of the screen.
  static const path = '/projects/:projectId/reports/periodic/:number';

  /// The address of the report [number] of the project [projectId].
  static String pathOf(String projectId, int number) => '/projects/$projectId/reports/periodic/$number';

  /// The surplus.
  static const surplusKey = Key('periodicReport.surplus');

  /// The expenses' difference.
  static const differenceKey = Key('periodicReport.difference');

  /// The report's number and the day it was issued.
  static const titleKey = Key('periodicReport.title');

  /// The section [name].
  static Key sectionKey(String name) => Key('periodicReport.section.$name');

  /// The line [line] of the section [section]: a fixed line's name, or a listed line's number in the report, which keeps no id for its accounts or categories and
  /// does not keep their names apart.
  static Key lineKey(String section, String line) => Key('periodicReport.line.$section.$line');

  /// The project.
  final Project project;

  /// Opens the report this screen reads and disposes as it closes, so a report opened never stays in memory after its screen (findings row 702).
  final PeriodicReport Function() openReport;

  /// The way to its files.
  final ReportFiles files;

  @override
  State<PeriodicReportScreen> createState() => _PeriodicReportScreenState();
}

class _PeriodicReportScreenState extends State<PeriodicReportScreen> {
  late final _report = widget.openReport();

  @override
  void initState() {
    super.initState();
    _report.loadOnOpen();
  }

  @override
  void dispose() {
    _report.dispose();
    super.dispose();
  }

  Widget _line(Key key, String label, double amount, {bool isStrong = false}) => _figure(key, label, formatMoney(amount), isStrong: isStrong);

  /// A line saying [figure], written already, as [_line] says an amount.
  Widget _figure(Key key, String label, String figure, {bool isStrong = false}) {
    final style = isStrong ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: amountLine(key, label, figure, labelStyle: style, amountStyle: style),
    );
  }

  /// «فرق المطابقة» with the day the count found it, as the report's PDF says it (redix-api #227 D3); none for no count or a report issued before.
  String _reconciled(Words words, PeriodicReportFigures report) =>
      report.wasReconciled ? '${words.reconciliationsDifference} (${formatDate(widget.project.clockOf(report.reconciledAt))})' : words.reconciliationsDifference;

  Widget _section(String name, String title, List<Widget> lines) => Card.outlined(
    key: PeriodicReportScreen.sectionKey(name),
    margin: const EdgeInsets.only(bottom: AppGap.medium),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(title, key: PeriodicReportScreen.sectionKey(name).title, style: Theme.of(context).textTheme.titleSmall), ...lines]),
    ),
  );

  Widget _body(PeriodicReportFigures report) {
    final words = Words.of(context);
    final project = widget.project;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(partsLine(['${words.reportsReportNumber} ${report.number}', formatDate(widget.project.clockOf(report.issuedAt))]), key: PeriodicReportScreen.titleKey, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppGap.small),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ReportFileButtons(
            files: widget.files,
            address: '/projects/${project.id}/periodic-reports/${report.number}',
            name: 'report-${report.number}',
            reason: project.lacking(Permission.downloadReports, Words.of(context)),
            kinds: const [ReportFileKind.pdf, ReportFileKind.excel, ReportFileKind.print],
          ),
        ),
        _section('accounts', words.accountsTitle, [
          for (final (number, account) in report.accounts.indexed) _line(PeriodicReportScreen.lineKey('accounts', '$number'), account.label, account.amount),
          _line(PeriodicReportScreen.lineKey('accounts', 'total'), words.reportsAccountsTotal, report.accountsTotal, isStrong: true),
        ]),
        _section('expenses', words.summaryExpenses, [
          _line(PeriodicReportScreen.lineKey('expenses', 'previous'), words.reportsPrevious, report.previousExpenses),
          _line(PeriodicReportScreen.lineKey('expenses', 'current'), words.reportsCurrent, report.expenses),
          _line(PeriodicReportScreen.differenceKey, words.reportsDifference, report.expensesDifference, isStrong: true),
        ]),
        _revenueSection(words, report),
        _section('categories', words.summaryByCategory, [
          for (final (number, category) in report.categories.indexed) _line(PeriodicReportScreen.lineKey('categories', '$number'), category.label, category.amount),
          _line(PeriodicReportScreen.lineKey('categories', 'total'), words.summaryExpenses, report.expenses, isStrong: true),
        ]),
        _surplusSection(words, report),
      ],
    );
  }

  /// The revenue by category and its total, with the net cost, the sales, the profit and its percent under it, then the partners' capital and\n/// distributions of a report holding them.
  Widget _revenueSection(Words words, PeriodicReportFigures report) => _section('revenue', words.summaryRevenue, [
    for (final (number, category) in report.revenueCategories.indexed) _line(PeriodicReportScreen.lineKey('revenue', '$number'), category.label, category.amount),
    _line(PeriodicReportScreen.lineKey('revenue', 'total'), words.summaryRevenue, report.revenue, isStrong: true),
    _line(PeriodicReportScreen.lineKey('revenue', 'netCost'), words.summaryNetCost, report.netCost),
    _line(PeriodicReportScreen.lineKey('revenue', 'sales'), words.itemsSales, report.sales),
    _line(PeriodicReportScreen.lineKey('revenue', 'netProfit'), words.summaryNetProfit, report.netProfit),
    _figure(PeriodicReportScreen.lineKey('revenue', 'profitPercent'), words.summaryProfitPercent, formatShare(report.profitPercent)),
    if (report.holdsPartners) ...[
      _line(PeriodicReportScreen.lineKey('partners', 'capital'), words.itemsCapital, report.capital),
      _line(PeriodicReportScreen.lineKey('partners', 'distributions'), words.itemsDistributions, report.distributions),
    ],
  ]);

  /// The surplus, the reconciliation's difference, and what waits for approval, of each kind that has any.
  Widget _surplusSection(Words words, PeriodicReportFigures report) => _section('surplus', words.reportsSurplus, [
    _line(PeriodicReportScreen.surplusKey, words.reportsSurplus, report.surplus, isStrong: true),
    _line(PeriodicReportScreen.lineKey('surplus', 'reconciliation'), _reconciled(words, report), report.reconciliationDifference),
    if (report.waiting.expensesCount > 0)
      _line(PeriodicReportScreen.lineKey('surplus', 'pendingExpenses'), counted(words.reportsPendingExpenses, report.waiting.expensesCount), report.waiting.expensesAmount),
    if (report.waiting.revenueCount > 0)
      _line(PeriodicReportScreen.lineKey('surplus', 'pendingRevenue'), counted(words.reportsPendingRevenue, report.waiting.revenueCount), report.waiting.revenueAmount),
    if (report.waiting.partnersCount > 0)
      _line(PeriodicReportScreen.lineKey('surplus', 'pendingPartners'), counted(words.reportsPendingPartnersEquity, report.waiting.partnersCount), report.waiting.partnersAmount),
  ]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.reportsPeriodic, subject: widget.project.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [ApiObjectBody(object: _report, builder: _body)]),
    );
  }
}

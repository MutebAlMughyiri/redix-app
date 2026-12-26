// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../accounts/difference_band.dart';
import '../auth/permission.dart';
import '../format/number_format.dart';
import '../projects/project.dart';
import '../reports/summary.dart';
import '../reports/waiting_figures.dart';
import '../ui/api_object_body.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import '../ui/app_color.dart';
import '../reports/category_share.dart';
import '../format/parts_line.dart';
import '../ui/amount_line.dart';

/// The project's figures at a glance (UC-049): what waits for approval, for whoever sees the approvals with See summary or without it, as the web's home draws it
/// (redix-api findings row 638), the surplus, the completion (UC-063), the reconciliation difference, and the revenue and expenses
/// totals, each opening to its categories with their totals, رأس المال among them (redix-api #109). A category opens nothing: its items and their reports are on
/// الإيرادات والمصروفات, from the home's buttons (the owner, 9 Nov 2026).
class SummaryCard extends StatefulWidget {
  /// The card of [summary] in [project], saying what [waiting] holds and calling [onApprovals] for it.
  const SummaryCard({super.key, required this.project, required this.summary, required this.waiting, required this.onApprovals});

  /// The line saying how many wait for approval.
  static const pendingKey = Key('summary.pending');

  /// The surplus.
  static const surplusKey = Key('summary.surplus');

  /// The revenue.
  static const revenueKey = Key('summary.revenue');

  /// The expenses.
  static const expensesKey = Key('summary.expenses');

  /// The partners' equity under the revenue and expenses (redix-api #226 D7).
  static const partnersKey = Key('summary.partners');

  /// The partners' equity line [name]: capital, netProfit or distributions, as the web's summary names it.
  static Key partnersLineKey(String name) => Key('summary.partners.$name');

  /// The category [id], under the side opened.
  static Key categoryKey(String id) => Key('summary.category.$id');

  /// The reconciliation difference.
  static const differenceKey = Key('summary.difference');

  /// The completion.
  static const completionKey = Key('summary.completion');

  /// The card.
  static const cardKey = Key('summary.card');

  /// The bar of the completion.
  static const completionBarKey = Key('summary.completionBar');

  /// The line saying why the figures are not shown, in place of them (redix-api #208 R4).
  static const reasonKey = Key('summary.reason');

  /// The project.
  final Project project;

  /// Its figures.
  final Summary summary;

  /// What waits for approval in it.
  final Waiting waiting;

  /// Opens what waits for approval.
  final VoidCallback onApprovals;

  @override
  State<SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<SummaryCard> {
  /// The side whose categories show: one at most, none at first.
  var _opened = <SummarySide>{};

  @override
  void initState() {
    super.initState();
    if (widget.project.may(Permission.seeSummary)) {
      widget.summary.loadOnOpen();
    }
    if (widget.project.may(Permission.seeApprovals)) {
      widget.waiting.loadOnOpen();
    }
  }

  Widget _tile(String label, Key key, SummarySide side, SummaryFigures figures) => Expanded(
    child: Card.filled(
      key: key.card,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key.body,
        onTap: () => setState(() => _opened = _opened.contains(side) ? {} : {side}),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(label, key: key.label, style: Theme.of(context).textTheme.bodySmall)),
                  Icon(_opened.contains(side) ? Icons.expand_less : Icons.expand_more, key: key.icon, size: 18),
                ],
              ),
              Text(formatMoney(side.totalOf(figures)), key: key, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
        ),
      ),
    ),
  );

  /// The categories of the side opened, each with its total and its share of the side, with no heading over them: the tile tapped already names the side (the owner, 8 Nov
  /// 2026). None opens: their items are on الإيرادات والمصروفات (the owner, 9 Nov 2026).
  Widget _categories(SummarySide side, SummaryFigures figures) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final category in side.categoriesOf(figures))
        Padding(
          key: SummaryCard.categoryKey(category.id),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: CategoryShare(category: category, sideTotal: side.totalOf(figures), parts: SummaryCard.categoryKey(category.id)),
        ),
    ],
  );

  /// What waits for approval, as a card opening Approvals; nothing while nothing waits or the user does not see the approvals.
  Widget _waiting() => ListenableBuilder(
    listenable: widget.waiting,
    builder: (context, _) {
      final words = Words.of(context);
      final waiting = widget.waiting.value;
      if (waiting.count == 0 || !widget.project.may(Permission.seeApprovals)) {
        return const SizedBox.shrink();
      }
      return Card.filled(
        key: SummaryCard.pendingKey.card,
        margin: EdgeInsets.zero,
        color: AppColor.noticeSurface.of(context),
        child: ListTile(
          key: SummaryCard.pendingKey,
          title: Text(words.summaryPending.fill(['${waiting.count}']), key: SummaryCard.pendingKey.title),
          subtitle: Text(
            [
              words.summaryPendingHint,
              if (waiting.expensesCount > 0) labelled(counted(words.reportsPendingExpenses, waiting.expensesCount), formatMoney(waiting.expensesAmount)),
              if (waiting.revenueCount > 0) labelled(counted(words.reportsPendingRevenue, waiting.revenueCount), formatMoney(waiting.revenueAmount)),
              if (waiting.partnersCount > 0) labelled(counted(words.reportsPendingPartnersEquity, waiting.partnersCount), formatMoney(waiting.partnersAmount)),
            ].join('\n'),
            key: SummaryCard.pendingKey.subtitle,
          ),
          trailing: Icon(Icons.chevron_right, key: SummaryCard.pendingKey.icon),
          onTap: widget.onApprovals,
        ),
      );
    },
  );

  /// The partners' equity: the capital, the net profit - revenue less expenses - and the distributions, below zero, which add up to the surplus above
  /// (redix-api #226 R4), as the web's home shows them.
  Widget _partners(SummaryFigures figures) {
    final words = Words.of(context);
    return Card.filled(
      key: SummaryCard.partnersKey.card,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Text(words.categoriesSidePartnersEquity, key: SummaryCard.partnersKey.label, style: Theme.of(context).textTheme.bodySmall),
            for (final (name, label, figure) in [
              ('capital', words.itemsCapital, figures.capital),
              ('netProfit', words.summaryNetProfit, figures.netProfit),
              ('distributions', words.itemsDistributions, figures.distributions),
            ])
              amountLine(SummaryCard.partnersLineKey(name), label, formatMoney(figure)),
          ],
        ),
      ),
    );
  }

  Widget _figures(SummaryFigures figures) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(words.summarySurplus, key: SummaryCard.surplusKey.label, style: theme.textTheme.bodySmall),
        Text(formatHeadlineMoney(figures.surplus, words), key: SummaryCard.surplusKey, style: theme.textTheme.headlineMedium),
        Text(labelled(words.summaryCompletion, '${formatPlain(figures.completionPercent)}%'), key: SummaryCard.completionKey),
        LinearProgressIndicator(key: SummaryCard.completionBarKey, value: (figures.completionPercent / 100).clamp(0, 1)),
        if (figures.wasReconciled) DifferenceBand(label: words.summaryDifference, difference: figures.reconciliationDifference, figureKey: SummaryCard.differenceKey),
        Row(
          spacing: 8,
          children: [
            _tile(words.summaryRevenue, SummaryCard.revenueKey, SummarySide.revenue, figures),
            _tile(words.summaryExpenses, SummaryCard.expensesKey, SummarySide.expenses, figures),
          ],
        ),
        for (final side in _opened) _categories(side, figures),
        _partners(figures),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Card.outlined(
    key: SummaryCard.cardKey,
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _waiting(),
          widget.project.may(Permission.seeSummary)
              ? ApiObjectBody(object: widget.summary, builder: _figures)
              : Text(widget.project.lacking(Permission.seeSummary, Words.of(context)), key: SummaryCard.reasonKey),
        ],
      ),
    ),
  );
}

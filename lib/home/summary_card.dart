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
import '../projects/screen_needs.dart';
import '../reports/item_report_screen.dart';
import '../structure/category.dart';

/// The project's figures at a glance (UC-049), in the owner's order (28 Dec 2026, redix-api #229): what waits for approval, for whoever sees the approvals with See summary
/// or without it, as the web's home draws it (redix-api findings row 638); the surplus, the completion (UC-063) and the reconciliation difference; «رأس المال», opening its
/// report; the revenue and the expenses side by side, each opening its categories and their shares under its arrow (the owner, 28 Dec 2026, in place of #229 G8); the net
/// cost; and «البيع والربح» while «تفعيل البيع» is on, its «المبيعات» opening its report. A category opens nothing: its
/// items and their reports are on الإيرادات والمصروفات, from the home's buttons (the owner, 9 Nov 2026).
class SummaryCard extends StatefulWidget {
  /// The card of [summary] in [project], saying what [waiting] holds and calling [onApprovals] for it.
  const SummaryCard({super.key, required this.project, required this.summary, required this.waiting, required this.onApprovals, required this.onOpen});

  /// The line saying how many wait for approval.
  static const pendingKey = Key('summary.pending');

  /// The surplus.
  static const surplusKey = Key('summary.surplus');

  /// The revenue.
  static const revenueKey = Key('summary.revenue');

  /// The expenses.
  static const expensesKey = Key('summary.expenses');

  /// رأس المال, in a box of its own (redix-api #229).
  static const capitalKey = Key('summary.capital');

  /// The net cost, the expenses less the revenue (redix-api #229 R5).
  static const netCostKey = Key('summary.netCost');

  /// «البيع والربح», shown while «تفعيل البيع» is on (redix-api #229 D4).
  static const salesKey = Key('summary.sales');

  /// The line [name] of «البيع والربح»: sales, netCost, netProfit, profitPercent or distributions, as the web's summary names it.
  static Key salesLineKey(String name) => Key('summary.sales.$name');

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

  /// Opens a screen by its path: «رأس المال»'s and «المبيعات»'s reports (the owner, 28 Dec 2026).
  final ValueChanged<String> onOpen;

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

  /// [figure], labelled [label] and keyed [key], opening the report of the built-in item [itemId] when touched, as Project settings' button does, or quiet
  /// saying why when touched and held while the user may not open it (redix-api #208 R1, D14: gray, never hidden; the owner, 28 Dec 2026).
  Widget _opening(Key key, String label, String figure, String itemId, BuiltIn builtIn) {
    final lacking = widget.project.lackingAny(screenNeeds(ItemReportScreen.path, builtIn: builtIn), Words.of(context));
    final style = AppColor.quiet.textUnless(context, lacking.isEmpty);
    return Tooltip(
      message: lacking,
      child: InkWell(
        key: key.body,
        onTap: lacking.isEmpty ? () => widget.onOpen(ItemReportScreen.pathOf(widget.project.id, itemId)) : null,
        child: amountLine(key, label, figure, labelStyle: style, amountStyle: style),
      ),
    );
  }

  /// A box of the card holding [children], keyed [key]'s card part.
  Widget _box(Key key, List<Widget> children) => Card.filled(
    key: key.card,
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: children),
    ),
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

  /// «البيع والربح»: the sales, the net cost, the profit - the sales less the net cost - its percent of the net cost, and the distributions, each as the API works it out
  /// (BR-07, redix-api #229 D3), as the web's home shows them.
  Widget _salesAndProfit(SummaryFigures figures) {
    final words = Words.of(context);
    return _box(SummaryCard.salesKey, [
      Text(words.summarySalesAndProfit, key: SummaryCard.salesKey.label, style: Theme.of(context).textTheme.bodySmall),
      _opening(SummaryCard.salesLineKey('sales'), words.itemsSales, formatMoney(figures.sales), widget.project.salesItemId, BuiltIn.sales),
      for (final (name, label, figure) in [
        ('netCost', words.summaryNetCost, formatMoney(figures.netCost)),
        ('netProfit', words.summaryNetProfit, formatMoney(figures.netProfit)),
        ('profitPercent', words.summaryProfitPercent, '${formatPlain(figures.profitPercent)}%'),
        ('distributions', words.itemsDistributions, formatMoney(figures.distributions)),
      ])
        amountLine(SummaryCard.salesLineKey(name), label, figure),
    ]);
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
        _box(SummaryCard.capitalKey, [_opening(SummaryCard.capitalKey, words.itemsCapital, formatMoney(figures.capital), widget.project.capitalItemId, BuiltIn.capital)]),
        Row(
          spacing: 8,
          children: [
            _tile(words.summaryRevenue, SummaryCard.revenueKey, SummarySide.revenue, figures),
            _tile(words.summaryExpenses, SummaryCard.expensesKey, SummarySide.expenses, figures),
          ],
        ),
        for (final side in _opened) _categories(side, figures),
        _box(SummaryCard.netCostKey, [
          amountLine(SummaryCard.netCostKey, words.summaryNetCost, formatMoney(figures.netCost)),
          Text(words.summaryNetCostHint, key: SummaryCard.netCostKey.subtitle, style: theme.textTheme.bodySmall),
        ]),
        if (widget.project.sells) _salesAndProfit(figures),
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

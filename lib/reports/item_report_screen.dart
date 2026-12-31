// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../entries/add_entry_button.dart';
import '../entries/entry_tables.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_object_body.dart';
import '../ui/app_gap.dart';
import '../ui/list_search.dart';
import '../ui/search_scope.dart';
import '../ui/search_icons.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../ui/search_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import '../structure/built_in.dart';
import '../structure/item_table_kind.dart';
import '../structure/column_holds.dart';
import 'item_report.dart';
import 'report_files.dart';
import 'report_file_kind.dart';
import 'report_file_buttons.dart';
import '../ui/refusal_text.dart';
import '../ui/amount_line.dart';
import '../ui/row_stripe.dart';

/// Everything spent on one item (UC-050): its tables in their order, a contract's with its value, paid and remaining, each with its share of the item when its sheet calculates it (redix-api #193, R32, R37); or one contract's table alone, as
/// Contracts opens it (the owner, 12 Nov 2026). The search line over them keeps the rows holding what was typed, and every row of a table whose own name holds it (redix-app #104);
/// the totals stay the item's.
class ItemReportScreen extends StatefulWidget {
  /// The report at [address], an item's or the contract [contractId]'s, of [project], read through [report], its «إضافة قيد» opening on one of [tables].
  const ItemReportScreen({super.key, required this.project, required this.address, required this.openReport, required this.files, required this.tables, this.contractId = ''});

  /// The report's address on the API, which its files are named after.
  final String address;

  /// The way to its files.
  final ReportFiles files;

  /// The tables on offer, which its «إضافة قيد» opens on (redix-api #228).
  final EntryTables tables;

  /// The contract whose table it holds alone; empty for an item's report.
  final String contractId;

  /// The address of the screen.
  static const path = '/projects/:projectId/reports/items/:itemId';

  /// The address of the report of the item [itemId] in the project [projectId].
  static String pathOf(String projectId, String itemId) => '/projects/$projectId/reports/items/$itemId';

  /// The address of the screen holding one contract's table.
  static const contractPath = '/projects/:projectId/reports/contracts/:contractId';

  /// The address of the report of the contract [contractId] in the project [projectId].
  static String contractPathOf(String projectId, String contractId) => '/projects/$projectId/reports/contracts/$contractId';

  /// The item's total.
  static const totalKey = Key('itemReport.total');

  /// «إضافة قيد», at the top beside the files (redix-api #228).
  static const addEntryKey = Key('itemReport.addEntry');

  /// The total of the table [id].
  static Key tableTotalKey(String id) => Key('itemReport.tableTotal.$id');

  /// The share of the item the table [id] is, when its sheet calculates it.
  static Key tableShareKey(String id) => Key('itemReport.tableShare.$id');

  /// The row of the entry [id].
  static Key rowKey(String id) => Key('itemReport.row.$id');

  /// The figures of the contract [id].
  static Key contractKey(String id) => Key('itemReport.contract.$id');

  /// The alert of the overrun contract [id].
  static Key overrunKey(String id) => Key('itemReport.overrun.$id');

  /// The partner's line [name] of the table [id] in توزيعات الأرباح: capital, share, rate, profit, due or remaining, as the web names it.
  static Key partnerKey(String id, String name) => Key('itemReport.partner.$id.$name');

  /// The alert of the partner of the table [id] who took more than is due to them.
  static Key overdrawnKey(String id) => Key('itemReport.partner.$id.overdrawn');

  /// The card of the table [id].
  static Key tableKey(String id) => Key('itemReport.table.$id');

  /// The rows of the table [id], in its card, or alone when the item holds that one table.
  static Key rowsKey(String id) => Key('itemReport.rows.$id');

  /// The project.
  final Project project;

  /// Opens the report this screen reads and disposes as it closes, so a report opened never stays in memory after its screen (findings row 702).
  final ItemReport Function() openReport;

  @override
  State<ItemReportScreen> createState() => _ItemReportScreenState();
}

class _ItemReportScreenState extends State<ItemReportScreen> {
  late final _itemReport = widget.openReport();
  var _typed = '';

  @override
  void initState() {
    super.initState();
    _itemReport.loadOnOpen();
  }

  @override
  void dispose() {
    _itemReport.dispose();
    super.dispose();
  }

  /// What a row is searched by: what it shows under its columns, and its amount.
  static String _textOf(ItemEntryRow row) => [...row.values, formatDate(row.date), searchableAmount(row.amount)].join(' ');

  /// A row as its table prints it (redix-api #129, R1): «الوصف» its title, then what it shows under each other column of its table, a date and an amount as the app writes them, then its amount.
  Widget _row(ItemEntryRow row, List<ReportColumn> columns) {
    final descriptionIndex = columns.indexWhere((column) => column.holds == ColumnHolds.description);
    final details = [
      for (var index = 0; index < columns.length && index < row.values.length; index++)
        if (index != descriptionIndex && row.values[index].isNotEmpty) labelled(columns[index].name, columns[index].holds.shown(row.values[index])),
    ];
    return ListTile(
      key: ItemReportScreen.rowKey(row.entryId),
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(descriptionIndex >= 0 && descriptionIndex < row.values.length ? row.values[descriptionIndex] : '', key: ItemReportScreen.rowKey(row.entryId).title),
      subtitle: Text(partsLine(details), key: ItemReportScreen.rowKey(row.entryId).subtitle),
      trailing: Text(formatMoney(row.amount), key: ItemReportScreen.rowKey(row.entryId).trailing),
    );
  }

  /// The [rows] of [table], each striped as its place says.
  Widget _rows(TableReport table, List<ItemEntryRow> rows) => Column(
    key: ItemReportScreen.rowsKey(table.id),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final (index, row) in rows.indexed) RowStripe(index: index, child: _row(row, table.columns))],
  );

  Widget _table(ItemReportFigures report, TableReport table, List<ItemEntryRow> rows, Words words) => Card.outlined(
    key: ItemReportScreen.tableKey(table.id),
    margin: const EdgeInsets.only(bottom: AppGap.medium),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(table.name, key: ItemReportScreen.tableKey(table.id).title, style: Theme.of(context).textTheme.titleSmall)),
              Text(formatMoney(table.total), key: ItemReportScreen.tableTotalKey(table.id), style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          if (report.showsTablePercentages) Text(labelled(words.reportsPartnerShare, formatShare(table.share)), key: ItemReportScreen.tableShareKey(table.id)),
          if (table.kind == ItemTableKind.contract) Text(table.contractLineIn(words), key: ItemReportScreen.contractKey(table.id)),
          if (table.isOverrun) refusalText(context, words.reportsOverrun, ItemReportScreen.overrunKey(table.id)),
          if (report.builtIn == BuiltIn.distributions) ..._partner(table, words),
          _rows(table, rows),
        ],
      ),
    ),
  );

  /// What a partner's table in توزيعات الأرباح says under its total, as the web's partnerLines do (UC-040, redix-api #226): the capital of their table in رأس المال,
  /// their share of the whole capital, the profit rate, their profit, what is due to them and what remains, with the alert when they took more (D3).
  List<Widget> _partner(TableReport table, Words words) {
    final partner = table.partner;
    return [
      for (final (name, label, figure) in [
        ('capital', words.itemsCapital, formatMoney(partner.capital)),
        ('share', words.reportsPartnerShare, formatShare(partner.share)),
        ('rate', words.reportsProfitRate, formatShare(partner.rate)),
        ('profit', words.reportsProfit, formatMoney(partner.profit)),
        ('due', words.reportsDue, formatMoney(partner.due)),
        ('remaining', words.contractsRemaining, formatMoney(partner.remaining)),
      ])
        amountLine(ItemReportScreen.partnerKey(table.id, name), label, figure),
      if (partner.isOverdrawn) refusalText(context, words.reportsOverdrawn, ItemReportScreen.overdrawnKey(table.id)),
    ];
  }

  /// The report as [report] holds it: the item's total, «إضافة قيد» and its files, and the tables holding what was typed.
  Widget _report(ItemReportFigures report, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      headlineFigure(ItemReportScreen.totalKey, words.reportsItemTotal, formatHeadlineMoney(report.total, words), labelStyle: Theme.of(context).textTheme.titleMedium, figureStyle: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppGap.medium),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AddEntryButton(buttonKey: ItemReportScreen.addEntryKey, project: widget.project, tables: widget.tables, side: report.side, itemId: report.itemId, tableId: widget.contractId),
            ReportFileButtons(files: widget.files, address: widget.address, name: report.itemName, reason: widget.project.lacking(Permission.downloadReports, Words.of(context)), kinds: const [ReportFileKind.pdf, ReportFileKind.excel]),
          ],
        ),
      ),
      for (final table in report.tables)
        if (ListSearch.groupOf(table.name, table.rows, _textOf, _typed) case (isShown: true, :final children))
          report.holdsOneTable ? _rows(table, children) : _table(report, table, children, words),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: _itemReport,
      builder: (context, _) {
        final report = _itemReport.value;
        return SearchScope(
          onTyped: (typed) => setState(() => _typed = typed),
          child: Scaffold(
            appBar: AppBar(title: ScreenTitle(report.itemName, subject: report.categoryHoldsOthers ? report.categoryName : widget.project.name), actions: const [SearchIcons()]),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SearchLine(hint: words.commonSearchIn.fill([report.itemName])),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [ApiObjectBody(object: _itemReport, builder: (report) => _report(report, words))],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

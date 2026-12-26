// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/format/number_format.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/app_color.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/report_files.dart';
import 'package:redix/reports/report_file_buttons.dart';

import 'package:redix/ui/screen_title.dart';
import '../app_harness.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Map<String, Object> figures({int pendingCount = 0, double surplus = 1000, bool wasReconciled = false, double difference = 0, double completion = 0}) => {
    'revenue': 5000,
    'expenses': 4000,
    'surplus': surplus,
    'wasReconciled': wasReconciled,
    'reconciliationDifference': difference,
    'waiting': waiting(expensesCount: pendingCount, expensesAmount: pendingCount * 100.0),
    'completionPercent': completion,
    'categories': [
      {
        'id': 'category-1',
        'name': 'التشطيب',
        'standsAlone': false,
        'total': 4000,
        'entryCount': 0,
        'items': [
          {'id': 'item-1', 'name': 'البلاط', 'total': 3000, 'entryCount': 1, 'tableCount': 1},
          {'id': 'item-2', 'name': 'الجبس', 'total': 1000, 'entryCount': 1, 'tableCount': 1},
        ],
      },
    ],
    'revenueCategories': [
      {
        'id': 'category-capital',
        'name': 'رأس المال',
        'standsAlone': false,
        'total': 4000,
        'entryCount': 0,
        'items': [
          {'id': 'item-capital', 'name': 'رأس المال', 'total': 4000, 'entryCount': 1, 'tableCount': 1},
        ],
      },
      {
        'id': 'category-9',
        'name': 'الإيرادات',
        'standsAlone': false,
        'total': 1000,
        'entryCount': 0,
        'items': [
          {'id': 'item-9', 'name': 'استرجاع ضرائب', 'total': 1000, 'entryCount': 1, 'tableCount': 1},
        ],
      },
    ],
  };

  Future<FakeApi> openHome(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة']);
    arrange(api);
    await openProject(tester, api);
    return api;
  }

  testWidgets('AC-34.1: the home shows the surplus, revenue, expenses and the difference', (tester) async {
    await openHome(tester, (api) => api.summaryAnswer = figures(wasReconciled: true, difference: -348.06));

    expect(tester.widget<Text>(find.byKey(SummaryCard.surplusKey)).data, '1,000.00 ر.س');
    expect(tester.widget<Text>(find.byKey(SummaryCard.revenueKey)).data, '5,000.00');
    expect(tester.widget<Text>(find.byKey(SummaryCard.expensesKey)).data, '4,000.00');
    expect(tester.widget<Text>(find.byKey(SummaryCard.differenceKey)).data, '(348.06)');
  });

  testWidgets('before any reconciliation there is no difference to show', (tester) async {
    await openHome(tester, (api) => api.summaryAnswer = figures());

    expect(find.byKey(SummaryCard.differenceKey), findsNothing);
  });

  testWidgets('what waits opens the inbox, and coming back after approving there reads the figures again (redix-app #122 R8)', (tester) async {
    final api = await openHome(tester, (api) {
      api.summaryAnswer = figures(pendingCount: 6);
      api.addPending();
    });

    expect(text(tester, SummaryCard.pendingKey.title), 'en summary.pending'.replaceFirst('{0}', '6'));
    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.pendingKey)));
    expect(text(tester, ScreenTitle.titleKey), 'en approvals.title');

    api.summaryAnswer = figures(surplus: 2500);
    await act(tester, api, () => tester.tap(find.byKey(ApprovalsScreen.approveKey('entry-0'))));
    await act(tester, api, () => tester.pageBack());

    expect(tester.widget<Text>(find.byKey(SummaryCard.surplusKey)).data, '2,500.00 ر.س');
  });

  testWidgets('coming back from approving reads the latest entries again (redix-app #122 R8)', (tester) async {
    final api = await openHome(tester, (api) {
      api.summaryAnswer = figures(pendingCount: 1);
      api.addEntry();
      api.addPending();
    });
    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.pendingKey)));

    api.entryRows.single['status'] = 'approved';
    await act(tester, api, () => tester.tap(find.byKey(ApprovalsScreen.approveKey('entry-0'))));
    await act(tester, api, () => tester.pageBack());

    expect(frameOf(tester, 'entry-0'), AppColor.frame);
  });

  testWidgets('the owner, 9 Nov 2026: the home has no Refresh button, and pulling it down reads the latest entries again', (tester) async {
    final api = await openHome(tester, (api) {
      api.summaryAnswer = figures();
      api.addEntry();
    });

    api.entryRows.single['status'] = 'approved';
    expect(find.byIcon(Icons.refresh), findsNothing);
    await act(tester, api, () => tester.drag(listRows, const Offset(0, 1500)));

    expect(frameOf(tester, 'entry-0'), AppColor.frame);
  });

  testWidgets('Field sees the figures and no way to approve', (tester) async {
    await openHome(tester, (api) => api.summaryAnswer = figures(pendingCount: 6), permissions: field);

    expect(find.byKey(SummaryCard.surplusKey), findsOneWidget);
    expect(find.byKey(SummaryCard.pendingKey), findsNothing);
  });

  /// Opens المصروفات or الإيرادات, [side], from the home's buttons (the owner, 9 and 12 Nov 2026).
  Future<void> openSide(WidgetTester tester, FakeApi api, SummarySide side) => scrollAndTap(tester, api, HomeScreen.itemReportsKey('project-0', side));

  testWidgets('the categories show only once a tile is tapped: expenses opens the expense categories, revenue the revenue ones, each with its total', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());

    expect(find.byKey(SummaryCard.categoryKey('category-1')), findsNothing);
    expect(find.byKey(SummaryCard.categoryKey('category-9')), findsNothing);

    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.expensesKey)));
    expect(find.byKey(SummaryCard.categoryKey('category-1')), findsOneWidget);
    expect(find.byKey(SummaryCard.categoryKey('category-9')), findsNothing);

    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.revenueKey)));
    expect(find.byKey(SummaryCard.categoryKey('category-9')), findsOneWidget);
    expect(find.byKey(SummaryCard.categoryKey('category-1')), findsNothing);
    expect(text(tester, SummaryCard.categoryKey('category-capital').trailing), formatMoney(4000));
    expect(text(tester, SummaryCard.categoryKey('category-9').trailing), formatMoney(1000));

    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.revenueKey)));
    expect(find.byKey(SummaryCard.categoryKey('category-9')), findsNothing);
  });

  testWidgets("the owner, 9 Nov 2026: a category on the home opens nothing; its items and their reports are on المصروفات and الإيرادات", (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.expensesKey)));

    await act(tester, api, () => tester.tap(find.byKey(SummaryCard.categoryKey('category-1'))));

    expect(text(tester, SummaryCard.categoryKey('category-1').title), 'التشطيب');
    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsNothing);
    expect(find.byKey(ItemReportScreen.totalKey), findsNothing);
    expect(text(tester, HomeScreen.itemReportsKey('project-0', SummarySide.expenses).label), 'en summary.expenses');
    expect(text(tester, HomeScreen.itemReportsKey('project-0', SummarySide.revenue).label), 'en summary.revenue');
  });

  testWidgets('the owner, 12 Nov 2026: المصروفات and الإيرادات are two screens, each its own side\'s categories, with no switch between them', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.expenses);

    expect(text(tester, ScreenTitle.titleKey), 'en summary.expenses');
    expect(find.byType(SegmentedButton<SummarySide>), findsNothing);
    expect(find.byKey(ItemReportsScreen.categoryKey('category-1')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.categoryKey('category-9')), findsNothing);

    await act(tester, api, () => tester.pageBack());
    await openSide(tester, api, SummarySide.revenue);

    expect(text(tester, ScreenTitle.titleKey), 'en summary.revenue');
    expect(find.byKey(ItemReportsScreen.categoryKey('category-9')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.categoryKey('category-1')), findsNothing);
  });

  testWidgets("BR-06, redix-api #109: the revenue side is its categories in the structure's order, رأس المال first like any other, each with its total", (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.revenue);

    expect(text(tester, ItemReportsScreen.categoryKey('category-capital').title), 'رأس المال');
    expect(text(tester, ItemReportsScreen.categoryKey('category-capital').trailing), formatMoney(4000));
    expect(text(tester, ItemReportsScreen.categoryKey('category-9').trailing), formatMoney(1000));
    expect(tester.getTopLeft(find.byKey(ItemReportsScreen.categoryKey('category-capital'))).dy < tester.getTopLeft(find.byKey(ItemReportsScreen.categoryKey('category-9'))).dy, isTrue);
  });

  testWidgets('redix-api findings row 328: each item names how many of its tables hold an entry and how many entries it holds, each category its items and entries', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.revenue);

    expect(text(tester, ItemReportsScreen.categoryKey('category-capital').subtitle), 'en reports.itemsCount 1 · en reports.entriesCount 0');
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-capital'))));
    expect(text(tester, ItemReportsScreen.itemKey('item-capital').subtitle), 'en reports.tablesCount 1 · en reports.entriesCount 1');
  });

  testWidgets('redix-api findings row 328: an item the API sends without counts, as it leaves out a 0, holds no table and no entry', (tester) async {
    final summary = figures();
    final capital = ((summary['revenueCategories']! as List<Object>).first as Map<String, Object>);
    capital.remove('entryCount');
    for (final item in capital['items']! as List<Object>) {
      (item as Map<String, Object>)
        ..remove('entryCount')
        ..remove('tableCount');
    }
    final api = await openHome(tester, (api) => api.summaryAnswer = summary);
    await openSide(tester, api, SummarySide.revenue);
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-capital'))));

    expect(text(tester, ItemReportsScreen.categoryKey('category-capital').subtitle), 'en reports.itemsCount 1 · en reports.entriesCount 0');
    expect(text(tester, ItemReportsScreen.itemKey('item-capital').subtitle), 'en reports.tablesCount 0 · en reports.entriesCount 0');
  });

  testWidgets('redix-api #109: رأس المال opens to its item like any category, and the item to its report, whose tables are its partners', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.revenue);
    expect(find.byKey(ItemReportsScreen.itemKey('item-capital')), findsNothing);

    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-capital'))));

    expect(text(tester, ItemReportsScreen.itemKey('item-capital').title), 'رأس المال');
    expect(text(tester, ItemReportsScreen.itemKey('item-capital').trailing), formatMoney(4000));
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.itemKey('item-capital'))));
    expect(find.byKey(ItemReportScreen.totalKey), findsOneWidget);
  });

  testWidgets('the surplus comes first, then the completion, then the difference', (tester) async {
    await openHome(tester, (api) => api.summaryAnswer = figures(wasReconciled: true, difference: 12));

    final surplus = tester.getTopLeft(find.byKey(SummaryCard.surplusKey)).dy;
    final completion = tester.getTopLeft(find.byKey(SummaryCard.completionKey)).dy;
    final difference = tester.getTopLeft(find.byKey(SummaryCard.differenceKey)).dy;
    expect(surplus < completion && completion < difference, isTrue);
  });

  testWidgets('redix-app #104: the search line keeps the categories whose name or an item\'s holds what was typed, open on those items, whichever way Arabic is spelled', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.expenses);

    await searchFor(tester, api, 'بلاط');
    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.itemKey('item-2')), findsNothing);

    await searchFor(tester, api, 'الجِبس');
    expect(find.byKey(ItemReportsScreen.itemKey('item-2')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsNothing);

    await searchFor(tester, api, 'تشطيب');
    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.itemKey('item-2')), findsOneWidget);

    await searchFor(tester, api, 'حديد');
    expect(find.byKey(ItemReportsScreen.categoryKey('category-1')), findsNothing);

    await searchFor(tester, api, '');
    expect(find.byKey(ItemReportsScreen.categoryKey('category-1')), findsOneWidget);
    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsNothing);
  });

  testWidgets('redix-app #104: an item\'s report keeps the rows holding what was typed, and every row of a table whose name holds it, a contract\'s among them; the total stays', (tester) async {
    Map<String, Object> line(String id, String description, double amount) => {
      'entryId': id,
      'date': '2026-11-02',
      'amount': amount,
      'isOutsideContract': false,
      'values': [description],
    };
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    api.itemReportAnswer = {
      'itemName': 'البلاط',
      'categoryName': 'التشطيب', 'categoryHoldsOthers': true,
      'total': 5600,
      'showsTablePercentages': false,
      'tables': [
        {'id': 'table-1', 'name': 'الدور الأرضي', 'kind': 'table', 'value': 0, 'hasNoValue': false, 'paid': 0, 'remaining': 0, 'isOverrun': false, 'total': 1600, 'share': 0, 'columns': [{'name': 'الوصف', 'holds': 'description'}], 'rows': [line('entry-a', 'بلاط المطبخ', 1000), line('entry-b', 'بلاط الحمام', 600)]},
        {'id': 'contract-1', 'name': 'مقاول البلاط', 'kind': 'contract', 'value': 5000, 'hasNoValue': false, 'paid': 4000, 'remaining': 1000, 'isOverrun': false, 'total': 4000, 'share': 0, 'columns': [{'name': 'الوصف', 'holds': 'description'}], 'rows': [line('entry-c', 'دفعة أولى', 4000)]},
      ],
    };
    await openSide(tester, api, SummarySide.expenses);
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-1'))));
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.itemKey('item-1'))));

    await searchFor(tester, api, 'الحمّام');
    expect(find.byKey(ItemReportScreen.rowKey('entry-b')), findsOneWidget);
    expect(find.byKey(ItemReportScreen.rowKey('entry-a')), findsNothing);
    expect(find.byKey(ItemReportScreen.tableKey('contract-1')), findsNothing);
    expect(text(tester, ItemReportScreen.totalKey), '${formatMoney(5600)} ر.س');

    await searchFor(tester, api, '٤٠٠٠');
    expect(find.byKey(ItemReportScreen.rowKey('entry-c')), findsOneWidget);
    expect(find.byKey(ItemReportScreen.tableKey('table-1')), findsNothing);

    await searchFor(tester, api, 'مقاول');
    expect(find.byKey(ItemReportScreen.rowKey('entry-c')), findsOneWidget);
    await searchFor(tester, api, 'الأرضي');
    expect(find.byKey(ItemReportScreen.rowKey('entry-a')), findsOneWidget);
    expect(find.byKey(ItemReportScreen.rowKey('entry-b')), findsOneWidget);
  });

  testWidgets('a category opens to its items with their totals, and an item opens its report', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await openSide(tester, api, SummarySide.expenses);

    expect(find.byKey(ItemReportsScreen.itemKey('item-1')), findsNothing);
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-1'))));
    expect(text(tester, ItemReportsScreen.itemKey('item-1').trailing), '3,000.00');

    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.itemKey('item-1'))));

    expect(find.byKey(ItemReportScreen.totalKey), findsOneWidget);
  });

  testWidgets('UC-063: everyone sees the completion the API computed, and no cost line beside it', (tester) async {
    await openHome(tester, (api) => api.summaryAnswer = figures(completion: 40), permissions: field);

    expect(tester.widget<Text>(find.byKey(SummaryCard.completionKey)).data, 'en summary.completion: 40%');
    expect(find.textContaining('summary.cost'), findsNothing, reason: 'the cost line left the summary on 7 Nov');
  });

  testWidgets('AC-30.1, redix-api #193 R32: an item report shows its total and each of its tables, a contract\'s with its value, what was paid and what remains', (tester) async {
    final api = await openHome(tester, (api) {
      api
        ..summaryAnswer = figures()
        ..itemReportAnswer = {
          'itemName': 'البلاط',
          'categoryName': 'التشطيب', 'categoryHoldsOthers': true,
          'total': 3000,
          'showsTablePercentages': false,
          'tables': [
            {
              'id': 'table-1',
              'name': 'البلاط',
              'kind': 'table', 'value': 0, 'hasNoValue': false, 'paid': 0, 'remaining': 0, 'isOverrun': false,
              'total': 1000,
              'share': 0,
              'columns': [
                {'name': 'الوصف', 'holds': 'description'},
                {'name': 'المورد', 'holds': 'supplier'},
                {'name': 'التاريخ', 'holds': 'entryDate'},
                {'name': 'سعر الحبة', 'holds': 'money'},
                {'name': 'اللون', 'holds': 'text'},
              ],
              'rows': [
                {'entryId': 'entry-1', 'date': '2026-10-01', 'amount': 1000, 'isOutsideContract': false, 'values': ['بلاط أرضيات', 'شركة A', '2026-10-01', '50', 'أبيض']},
              ],
            },
            {'id': 'contract-1', 'name': 'مقاول البلاط', 'kind': 'contract', 'value': 1500, 'hasNoValue': false, 'paid': 2000, 'remaining': -500, 'isOverrun': true, 'total': 2000, 'share': 0, 'columns': [{'name': 'الوصف', 'holds': 'description'}], 'rows': <Map<String, Object>>[]},
          ],
        };
    });
    await openSide(tester, api, SummarySide.expenses);
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-1'))));
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.itemKey('item-1'))));

    expect(tester.widget<Text>(find.byKey(ItemReportScreen.totalKey)).data, '3,000.00 ر.س');
    expect(tester.widget<Text>(find.byKey(ItemReportScreen.tableTotalKey('table-1'))).data, '1,000.00');
    final details = text(tester, ItemReportScreen.rowKey('entry-1').subtitle);
    expect(details, contains('اللون: أبيض'));
    expect(details, contains('المورد: شركة A'), reason: 'redix-api #129 R1: each of its table\'s columns shows, a list by its choice');
    expect(details, contains('سعر الحبة: 50.00'), reason: 'an amount shows as money');
    expect(text(tester, ItemReportScreen.rowKey('entry-1').title), 'بلاط أرضيات', reason: 'redix-api #129 D1: «الوصف» is the row\'s title, not one of its details');
    expect(find.textContaining('الوصف:'), findsNothing);
    expect(find.textContaining('رقم الفاتورة'), findsNothing);
    expect(find.byKey(ItemReportScreen.overrunKey('contract-1')), findsOneWidget);
    expect(text(tester, ItemReportScreen.contractKey('contract-1')), contains('(500.00)'));
  });

  /// The report of رأس المال, two partners' tables of 2,000 and 1,000 and one that gave nothing back, opened; with each one's share when [showsShares].
  Future<void> openCapitalReport(WidgetTester tester, {required bool showsShares}) async {
    Map<String, Object> table(String id, String name, double total, double share) => {
      'id': id,
      'name': name,
      'kind': 'table', 'value': 0, 'hasNoValue': false, 'paid': 0, 'remaining': 0, 'isOverrun': false,
      'total': total,
      'share': share,
      'columns': [{'name': 'الوصف', 'holds': 'description'}],
      'rows': <Map<String, Object>>[],
    };
    final api = await openHome(tester, (api) {
      api
        ..summaryAnswer = figures()
        ..itemReportAnswer = {
          'itemName': 'رأس المال',
          'categoryName': '', 'categoryHoldsOthers': true,
          'total': 3000,
          'showsTablePercentages': showsShares,
          'tables': [table('table-a', 'شريك أ', 2000, 66.6666666667), table('table-b', 'شريك ب', 1000, 33.3333333333)],
        };
    });
    await openSide(tester, api, SummarySide.expenses);
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.categoryKey('category-1'))));
    await act(tester, api, () => tester.tap(find.byKey(ItemReportsScreen.itemKey('item-1'))));
  }

  testWidgets('redix-api #193 R37, #226 D14: a sheet that shows its tables\' shares says each partner\'s with ten decimals, under its total', (tester) async {
    await openCapitalReport(tester, showsShares: true);

    expect(text(tester, ItemReportScreen.totalKey), '3,000.00 ر.س');
    expect(text(tester, ItemReportScreen.tableShareKey('table-a')), 'en reports.partnerShare: 66.6666666667%');
    expect(text(tester, ItemReportScreen.tableShareKey('table-b')), 'en reports.partnerShare: 33.3333333333%');
  });

  testWidgets('redix-api #193 R37: a sheet that does not calculate them says none', (tester) async {
    await openCapitalReport(tester, showsShares: false);

    expect(text(tester, ItemReportScreen.tableTotalKey('table-a')), '2,000.00');
    expect(find.byKey(ItemReportScreen.tableShareKey('table-a')), findsNothing);
  });

  testWidgets('the owner, 9 Nov 2026: Reports holds the periodic reports alone; the home opens the item reports and the VAT refund, and Contracts no files of its own', (tester) async {
    final api = await openHome(tester, (api) => api.summaryAnswer = figures());
    await showProjectSetting(tester, HomeScreen.vatKey('project-0'));
    expect(tester.widget<Text>(find.byKey(HomeScreen.vatKey('project-0').label)).data, 'en vat.title');
    await showProjectSetting(tester, HomeScreen.itemReportsKey('project-0', SummarySide.expenses));
    expect(find.byKey(HomeScreen.itemReportsKey('project-0', SummarySide.revenue)), findsOneWidget);

    await showProjectSetting(tester, HomeScreen.reportsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await scrollAndTap(tester, api, HomeScreen.reportsKey('project-0'));
    expect(find.byKey(ReportsScreen.periodicCardKey), findsOneWidget);
    for (final gone in ['en reports.contracts', 'en reports.partners', 'en vat.title', 'en reports.revenueAndExpenses']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    await act(tester, api, () => tester.pageBack());

    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));
    expect(find.byKey(ContractsScreen.addKey), findsOneWidget);
    expect(find.byKey(ReportFileButtons.buttonKey('contracts', ReportFileKind.pdf)), findsNothing, reason: 'the owner, 12 Nov 2026: each contract holds its own files in its ⋮');
  });
}

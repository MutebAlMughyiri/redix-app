// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/periodic_report_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

/// The partners' equity built into every project (redix-api #226): رأس المال and توزيعات الأرباح on the home, in their reports and in a periodic report.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;
  String reasonOf(WidgetTester tester, Key key) => tester.widget<Tooltip>(find.ancestor(of: find.byKey(key), matching: find.byType(Tooltip)).first).message!;

  Future<FakeApi> openHome(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة']);
    arrange(api);
    await openProject(tester, api);
    return api;
  }

  /// A partner's table of توزيعات الأرباح as the API answers it, with what the server reckoned of them.
  Map<String, Object> partnerTable(String id, String name, {double remaining = 600, bool isOverdrawn = false}) => {
    'id': id,
    'name': name,
    'kind': 'table', 'value': 0, 'hasNoValue': false, 'paid': 0, 'remaining': 0, 'isOverrun': false,
    'total': -400,
    'share': 0,
    'partner': {'capital': 1000000, 'share': 33.3333333333, 'rate': 33.3333333333, 'profit': 333333.3333, 'due': 1333333.3333, 'remaining': remaining, 'isOverdrawn': isOverdrawn},
    'columns': [{'name': 'الوصف', 'holds': 'description'}],
    'rows': <Map<String, Object>>[],
  };

  /// Opens the report of the built-in item [builtIn] from its Project settings button, the API answering [tables].
  Future<FakeApi> openBuiltIn(WidgetTester tester, String builtIn, List<Map<String, Object>> tables, {bool showsShares = false}) async {
    final api = await openHome(tester, (api) {
      api.itemReportAnswer = {
        'itemName': 'en items.$builtIn',
        'categoryName': '', 'categoryHoldsOthers': false,
        'total': -400,
        'showsTablePercentages': showsShares,
        'builtIn': builtIn,
        'tables': tables,
      };
    });
    final key = HomeScreen.builtInKey('project-0', 'project-0-$builtIn');
    await showProjectSetting(tester, key);
    await act(tester, api, () => tester.tap(find.byKey(key)));
    return api;
  }

  group("the home's partners' equity", () {
    testWidgets('redix-api #226 R4, D7: the summary shows the capital, the net profit and the distributions under the revenue and expenses', (tester) async {
      await openHome(tester, (api) => api.summaryAnswer = {...api.summaryAnswer, 'surplus': 1200, 'capital': 1000, 'netProfit': 300, 'distributions': 100});

      expect(text(tester, SummaryCard.partnersKey.label), 'en categories.sidePartnersEquity');
      expect(text(tester, SummaryCard.partnersLineKey('capital').label), 'en items.capital');
      expect(text(tester, SummaryCard.partnersLineKey('capital')), '1,000.00');
      expect(text(tester, SummaryCard.partnersLineKey('netProfit').label), 'en summary.netProfit');
      expect(text(tester, SummaryCard.partnersLineKey('netProfit')), '300.00');
      expect(text(tester, SummaryCard.partnersLineKey('distributions')), '100.00');
    });

    testWidgets("redix-api #226 A10: what waits of the partners' equity is counted and shown on its own line", (tester) async {
      await openHome(tester, (api) => api.summaryAnswer = {...api.summaryAnswer, 'waiting': waiting(expensesCount: 1, expensesAmount: 5, partnersCount: 2, partnersAmount: 200)});

      expect(text(tester, SummaryCard.pendingKey.title), 'en summary.pending'.replaceFirst('{0}', '3'));
      expect(text(tester, SummaryCard.pendingKey.subtitle), 'en summary.pendingHint\nen reports.pendingExpenses (1): 5.00\nen reports.pendingPartnersEquity (2): 200.00');
    });

    testWidgets('redix-api #226: nothing waiting of the partners\' equity adds no line', (tester) async {
      await openHome(tester, (api) => api.summaryAnswer = {...api.summaryAnswer, 'waiting': waiting(revenueCount: 1, revenueAmount: 70)});

      expect(text(tester, SummaryCard.pendingKey.subtitle), isNot(contains('reports.pendingPartnersEquity')));
    });
  });

  group('the two built-in buttons', () {
    testWidgets('redix-api #226 A2, D9: Project settings holds رأس المال and توزيعات الأرباح, each opening its report with its word for a name', (tester) async {
      await openBuiltIn(tester, 'distributions', [partnerTable('table-a', 'شريك أ')]);

      expect(tester.widget<ScreenTitle>(find.byType(ScreenTitle)).title, 'en items.distributions');
    });

    testWidgets('redix-api #226 A2, D9, #208 R1: without seePartnersEquity both are gray, never hidden, naming the permission', (tester) async {
      await openHome(tester, (api) {}, permissions: [...managerAndFinance]..remove('seePartnersEquity'));

      for (final builtIn in ['capital', 'distributions']) {
        final key = HomeScreen.builtInKey('project-0', 'project-0-$builtIn');
        await showProjectSetting(tester, key);
        expect(tester.widget<TextButton>(find.byKey(key)).onPressed, isNull, reason: builtIn);
        expect(reasonOf(tester, key), 'en permissions.needs «en permissions.seePartnersEquity»', reason: builtIn);
      }
    });
  });

  group("a partner's lines", () {
    testWidgets("redix-api #226 A13: a partner's table in توزيعات الأرباح shows their capital, share, profit rate, profit, what is due and what remains, every figure the API's", (tester) async {
      await openBuiltIn(tester, 'distributions', [partnerTable('table-a', 'شريك أ')]);

      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'capital')), '1,000,000.00');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'share')), '33.3333333333%');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'share').label), 'en reports.partnerShare');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'rate')), '33.3333333333%');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'profit')), '333,333.33');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'due')), '1,333,333.33');
      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'remaining')), '600.00');
      expect(find.byKey(ItemReportScreen.overdrawnKey('table-a')), findsNothing);
    });

    testWidgets('redix-api #226 A7, D3: a partner who took more than is due shows below zero with the alert', (tester) async {
      await openBuiltIn(tester, 'distributions', [partnerTable('table-a', 'شريك أ', remaining: -500, isOverdrawn: true)]);

      expect(text(tester, ItemReportScreen.partnerKey('table-a', 'remaining')), '(500.00)');
      expect(find.byKey(ItemReportScreen.overdrawnKey('table-a')), findsOneWidget);
    });

    testWidgets("redix-api #226: a lone partner keeps their card, so their lines show", (tester) async {
      await openBuiltIn(tester, 'distributions', [partnerTable('table-a', 'شريك أ')]);

      expect(find.byKey(ItemReportScreen.tableKey('table-a')), findsOneWidget);
    });

    testWidgets('redix-api #226: رأس المال shows no partner lines, only each table\'s share', (tester) async {
      final table = {...partnerTable('table-a', 'شريك أ'), 'share': 66.6666666667}..remove('partner');
      await openBuiltIn(tester, 'capital', [table, {...table, 'id': 'table-b', 'share': 33.3333333333}], showsShares: true);

      expect(text(tester, ItemReportScreen.tableShareKey('table-a')), 'en reports.partnerShare: 66.6666666667%');
      expect(find.byKey(ItemReportScreen.partnerKey('table-a', 'capital')), findsNothing);
    });
  });

  group("a periodic report's partners' equity", () {
    Future<FakeApi> openReport(WidgetTester tester, Map<String, Object> report) async {
      final api = await openHome(tester, (api) {
        api
          ..periodicRows.add({'number': 1, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 140})
          ..periodicAnswer = report;
      });
      await scrollAndTap(tester, api, HomeScreen.reportsKey('project-0'));
      await act(tester, api, () => tester.tap(find.byKey(ReportsScreen.periodicKey(1))));
      return api;
    }

    testWidgets("redix-api #226 G9: a report issued since the partners' equity was built in shows it, and what of it waited", (tester) async {
      await openReport(tester, {
        ...issuedReport(),
        'partnersCategories': [
          {'id': 'item-capital', 'name': 'رأس المال', 'total': 1000, 'entryCount': 1, 'items': <Map<String, Object>>[]},
        ],
        'capital': 1000,
        'netProfit': -140,
        'distributions': 0,
        'pendingPartnersCount': 2,
        'pendingPartnersAmount': 200,
      });

      final capital = PeriodicReportScreen.lineKey('partners', 'capital');
      await tester.ensureVisible(find.byKey(capital));
      expect(text(tester, capital), '1,000.00');
      expect(text(tester, PeriodicReportScreen.lineKey('partners', 'netProfit')), '(140.00)');
      final waited = PeriodicReportScreen.lineKey('surplus', 'pendingPartners');
      await tester.ensureVisible(find.byKey(waited));
      expect(text(tester, waited.label), 'en reports.pendingPartnersEquity (2)');
    });

    testWidgets('redix-api #226 G9: a report issued before reads back as it was, with no partners\' section', (tester) async {
      await openReport(tester, issuedReport());

      expect(find.byKey(PeriodicReportScreen.lineKey('partners', 'capital')), findsNothing);
      expect(find.byKey(PeriodicReportScreen.lineKey('surplus', 'pendingPartners')), findsNothing);
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/periodic_report_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// A periodic report's accounts and the difference the latest count found (the owner, 27 Dec 2026, redix-api #227).
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<void> openReport(WidgetTester tester, Map<String, Object> report) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة']);
    api
      ..periodicRows.add({'number': 1, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 140})
      ..periodicAnswer = report;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.reportsKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(ReportsScreen.periodicKey(1))));
  }

  testWidgets("redix-api #227 D1: a report totals its accounts as «إجمالي الحسابات», what the approved entries say, not the actual balances", (tester) async {
    await openReport(tester, issuedReport());

    expect(text(tester, PeriodicReportScreen.lineKey('accounts', 'total').label), 'en reports.accountsTotal');
    expect(text(tester, PeriodicReportScreen.lineKey('accounts', 'total')), '900.00');
  });

  testWidgets('redix-api #227 D3: the difference says the day the latest count found it', (tester) async {
    await openReport(tester, {...issuedReport(), 'reconciledAt': '2026-12-20T09:00:00Z'});

    final difference = PeriodicReportScreen.lineKey('surplus', 'reconciliation');
    await tester.ensureVisible(find.byKey(difference));
    expect(text(tester, difference.label), 'en reconciliations.difference (20.12.2026)');
    expect(text(tester, difference), '40.00');
  });

  testWidgets('redix-api #227 D3: a report with no count, or issued before, says the difference with no day', (tester) async {
    await openReport(tester, issuedReport());

    final difference = PeriodicReportScreen.lineKey('surplus', 'reconciliation');
    await tester.ensureVisible(find.byKey(difference));
    expect(text(tester, difference.label), 'en reconciliations.difference');
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/reports/summary_side.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// The owner, 11 Nov 2026: the home's Project settings come four to a page, two by two, swiped sideways with dots under them; the first page holds the four used most.
/// Nothing is kept: the card opens on its first page. Since 12 Nov المصروفات and الإيرادات are two buttons there; the second page opens with the built-in
/// items, رأس المال, توزيعات الأرباح and, since redix-api #229, المبيعات.
void main() {
  const project = 'project-0';
  final first = [HomeScreen.contractsKey(project), HomeScreen.reportsKey(project), HomeScreen.itemReportsKey(project, SummarySide.expenses), HomeScreen.itemReportsKey(project, SummarySide.revenue)];
  final second = [HomeScreen.builtInKey(project, '$project-capital'), HomeScreen.builtInKey(project, '$project-distributions'), HomeScreen.builtInKey(project, '$project-sales'), HomeScreen.suppliersKey(project)];
  final third = [HomeScreen.accountsKey(project), HomeScreen.vatKey(project), HomeScreen.approvalsKey(project), HomeScreen.documentsKey(project)];
  final fourth = [HomeScreen.projectInfoKey(project), HomeScreen.projectHistoryKey(project), HomeScreen.myPermissionsKey(project), HomeScreen.usersKey(project)];
  final fifth = [HomeScreen.permissionRequestsKey(project), HomeScreen.joinRequestsKey(project), HomeScreen.paymentMethodsKey(project)];

  /// The app started and the home of a project opened, in [locale], seen with [permissions].
  Future<FakeApi> openHome(WidgetTester tester, {List<String> permissions = managerAndFinance, Locale locale = const Locale('en')}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    await pumpRedix(tester, api, locale: locale, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey(project))));
    return api;
  }

  void expectPage(List<Key> shown, List<List<Key>> others) {
    for (final key in shown) {
      expect(find.byKey(key), findsOneWidget, reason: '$key');
    }
    for (final key in others.expand((page) => page)) {
      expect(find.byKey(key), findsNothing, reason: '$key');
    }
  }

  /// Which dot is the wide one, the page shown.
  int pageShown(WidgetTester tester, int pages) =>
      [for (var index = 0; index < pages; index++) tester.getSize(find.byKey(HomeScreen.settingsDotKey(project, index))).width].indexed.reduce((wide, dot) => dot.$2 > wide.$2 ? dot : wide).$1;

  testWidgets('redix-app #113: without seeVat the VAT refund page\'s button shows gray, saying why, never hidden', (tester) async {
    await openHome(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'seeVat') permission]);

    await swipeProjectSettings(tester);
    await swipeProjectSettings(tester);
    expect(isEnabled(tester, HomeScreen.vatKey(project)), isFalse);
    expect(reasonOf(tester, HomeScreen.vatKey(project)), 'en permissions.needs «en permissions.seeVat»');
  });

  testWidgets('redix-api #131, #208 R1: without seeing the reports, the expenses and the revenue, Reports, المصروفات and الإيرادات show gray, never hidden, and Contracts still opens', (tester) async {
    await openHome(tester, permissions: [for (final permission in managerAndFinance) if (!['seeReports', 'seeExpenses', 'seeRevenue'].contains(permission)) permission]);

    expectPage(first, [second, third, fourth, fifth]);
    expect(isEnabled(tester, HomeScreen.reportsKey(project)), isFalse);
    expect(isEnabled(tester, HomeScreen.itemReportsKey(project, SummarySide.expenses)), isFalse);
    expect(isEnabled(tester, HomeScreen.itemReportsKey(project, SummarySide.revenue)), isFalse);
    expect(isEnabled(tester, HomeScreen.contractsKey(project)), isTrue);
  });

  testWidgets('redix-api #131: with «يرى التقارير» Reports, المصروفات and الإيرادات open', (tester) async {
    await openHome(tester, permissions: reader);

    expect(isEnabled(tester, HomeScreen.reportsKey(project)), isTrue);
    expect(isEnabled(tester, HomeScreen.itemReportsKey(project, SummarySide.expenses)), isTrue);
    expect(isEnabled(tester, HomeScreen.itemReportsKey(project, SummarySide.revenue)), isTrue);
  });

  testWidgets('redix-app #110 R3: every Project settings button says its word alone, with no icon beside it', (tester) async {
    await openHome(tester);

    expect(find.descendant(of: find.byKey(HomeScreen.settingsPagesKey(project)), matching: find.byType(Icon)), findsNothing);
    expect(find.byKey(HomeScreen.contractsKey(project).label), findsOneWidget);
  });

  testWidgets('the card opens on its first page: the four used most, two by two, with a dot per page and the first one wide', (tester) async {
    await openHome(tester);

    expectPage(first, [second, third, fourth, fifth]);
    expect(tester.getTopLeft(find.byKey(first[0])).dy, tester.getTopLeft(find.byKey(first[1])).dy);
    expect(tester.getTopLeft(find.byKey(first[2])).dy, greaterThan(tester.getTopLeft(find.byKey(first[0])).dy));
    expect(find.byKey(HomeScreen.settingsDotKey(project, 4)), findsOneWidget);
    expect(find.byKey(HomeScreen.settingsDotKey(project, 5)), findsNothing);
    expect(pageShown(tester, 5), 0);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('in $language, each swipe toward the start of the line shows the next four, and its dot turns wide; swiped back, the page before', (tester) async {
      await openHome(tester, locale: Locale(language));

      await swipeProjectSettings(tester);
      expectPage(second, [first, third, fourth, fifth]);
      expect(pageShown(tester, 5), 1);
      expect(isEnabled(tester, HomeScreen.builtInKey(project, '$project-capital')), isTrue, reason: 'redix-api #226 D9: whoever sees the partners\' equity opens رأس المال');
      expect(isEnabled(tester, HomeScreen.builtInKey(project, '$project-sales')), isTrue, reason: 'redix-api #229: whoever sees the revenue opens المبيعات');

      await swipeProjectSettings(tester);
      expectPage(third, [first, second, fourth, fifth]);
      expect(isEnabled(tester, HomeScreen.vatKey(project)), isTrue, reason: 'redix-app #113: whoever holds seeVat opens the VAT refund page');
      await swipeProjectSettings(tester);
      expectPage(fourth, [first, second, third, fifth]);
      await swipeProjectSettings(tester);
      expectPage(fifth, [first, second, third, fourth]);
      expect(isEnabled(tester, HomeScreen.permissionRequestsKey(project)), isTrue, reason: 'redix-api #112, #208: whoever sees permission requests opens them');

      await swipeProjectSettings(tester, back: true);
      expectPage(fourth, [first, second, third, fifth]);
      expect(pageShown(tester, 5), 3);
    });
  }

  testWidgets('redix-api #193 R13, #208 R3: exporting and importing the project file alone export the tables and import a file from More info, which the API refuses when it holds entries they may not record', (tester) async {
    final api = await openHome(tester, permissions: [...member, 'exportProjectFile', 'importProjectFile']);
    await openProjectInfo(tester, api);

    for (final key in [ProjectInfoScreen.exportTablesKey, ProjectInfoScreen.importFileKey]) {
      await bringIntoView(tester, find.byKey(key));
      expect(isEnabled(tester, key), isTrue, reason: '$key');
    }
  });

  testWidgets('the pages go round: back from the first shows the last, and on from the last shows the first', (tester) async {
    await openHome(tester);

    await swipeProjectSettings(tester, back: true);
    expectPage(fifth, [first, second, third, fourth]);
    expect(pageShown(tester, 5), 4);

    await swipeProjectSettings(tester);
    expectPage(first, [second, third, fourth, fifth]);
    expect(pageShown(tester, 5), 0);
  });

  testWidgets('a page swiped to stays on coming back from a screen it opened, and the next start opens on the first page', (tester) async {
    final api = await openHome(tester);
    await scrollAndTap(tester, api, HomeScreen.accountsKey(project));
    await act(tester, api, () => tester.pageBack());
    expect(find.byKey(HomeScreen.accountsKey(project)), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await openHome(tester);
    expect(find.byKey(HomeScreen.accountsKey(project)), findsNothing);
    expect(find.byKey(HomeScreen.contractsKey(project)), findsOneWidget);
  });

  testWidgets('redix-api #208 R1: the pages hold every button: a field supervisor\'s Approvals, Users and Payment methods stand gray, and the pages stay five', (tester) async {
    await openHome(tester, permissions: field);

    for (final key in [HomeScreen.approvalsKey(project), HomeScreen.usersKey(project), HomeScreen.paymentMethodsKey(project)]) {
      await showProjectSetting(tester, key);
      expect(isEnabled(tester, key), isFalse, reason: '$key');
    }
    expect(find.byKey(HomeScreen.settingsDotKey(project, 4)), findsOneWidget);
    expect(find.byKey(HomeScreen.settingsDotKey(project, 5)), findsNothing);
  });
}

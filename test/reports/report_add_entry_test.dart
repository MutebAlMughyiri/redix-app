// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/structure/category.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/picker_field.dart';

import '../app_harness.dart';

/// «إضافة قيد» at the top of every report screen (redix-api #228): once, never beside a row, opening Add entry on the screen's first table on offer with the list
/// whole, and gray with the reason when there is none.
void main() {
  /// Every permission of the manager's but [taken].
  List<String> without(String taken) => [for (final permission in managerAndFinance) if (permission != taken) permission];

  /// A project holding Excavation on the expenses, Sales on the revenue and رأس المال with Partner A's and Partner B's tables, opened at its home with [permissions].
  Future<FakeApi> openHome(WidgetTester tester, {List<String> permissions = managerAndFinance, String status = 'active', void Function(FakeApi api)? arrange}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, status: status, units: ['الفلة']);
    api
      ..addStandingItem('project-0', 'Excavation')
      ..addStandingItem('project-0', 'Sales', side: Side.revenue)
      ..addCapital('project-0', ['Partner A', 'Partner B']);
    arrange?.call(api);
    await openProject(tester, api);
    return api;
  }

  /// The item named [name], as the test added it.
  Map<String, Object> itemNamed(FakeApi api, String name) =>
      [for (final category in api.categories['project-0']!) ...category['items']! as List<Map<String, Object>>].singleWhere((item) => item['name'] == name);

  /// The ids of رأس المال's tables, Partner A's first.
  List<String> partnersOf(FakeApi api) => FakeApi.tableIdsOf(itemNamed(api, 'رأس المال'));

  /// A table of a report as the API answers it, holding no row.
  Map<String, Object> reportTable(String id, String name) => {
    'id': id, 'name': name, 'kind': 'table', 'value': 0, 'hasNoValue': false, 'paid': 0, 'remaining': 0, 'isOverrun': false, 'total': 0, 'share': 0,
    'columns': [{'name': 'الوصف', 'holds': 'description'}], 'rows': <Map<String, Object>>[],
  };

  /// Opens رأس المال's report, the API answering its partners' tables.
  Future<void> openCapital(WidgetTester tester, FakeApi api) {
    final capital = itemNamed(api, 'رأس المال');
    api.itemReportAnswer = {
      ...api.itemReportAnswer,
      'itemName': 'en items.capital', 'categoryName': '', 'categoryHoldsOthers': false, 'side': Side.partnersEquity.name, 'builtIn': BuiltIn.capital.name,
      'showsTablePercentages': true,
      'tables': [for (final (index, id) in FakeApi.tableIdsOf(capital).indexed) reportTable(id, ['Partner A', 'Partner B'][index])],
    };
    return openFromTheHome(tester, api, ItemReportScreen.pathOf('project-0', capital['id']! as String));
  }

  /// Opens Expenses or Revenue from the home.
  Future<void> openSide(WidgetTester tester, FakeApi api, SummarySide side) => scrollAndTap(tester, api, HomeScreen.itemReportsKey('project-0', side));

  /// Taps [key], «إضافة قيد», and answers the table Add entry opens on, as its field shows it.
  Future<String> addEntryFrom(WidgetTester tester, FakeApi api, Key key) async {
    await tapVisible(tester, api, key);
    expect(find.byType(AddEntryScreen), findsOneWidget);
    return tester.widget<PickerField>(find.byKey(AddEntryScreen.tableKey.field)).value;
  }

  bool isGray(WidgetTester tester, Key key) => tester.widget<FilledButton>(find.byKey(key)).onPressed == null;

  String reasonOf(WidgetTester tester, Key key) => tester.widget<Tooltip>(find.ancestor(of: find.byKey(key), matching: find.byType(Tooltip)).first).message!;

  testWidgets("R7, R10: رأس المال shows one «إضافة قيد» at its top and none on its tables, opening Add entry on Partner A's table with every table still offered", (tester) async {
    final api = await openHome(tester);
    await openCapital(tester, api);
    final [partnerA, partnerB] = partnersOf(api);

    expect(find.byKey(ItemReportScreen.addEntryKey), findsOneWidget);
    expect(find.descendant(of: find.byKey(ItemReportScreen.tableKey(partnerA)), matching: find.byType(FilledButton)), findsNothing);
    expect(await addEntryFrom(tester, api, ItemReportScreen.addEntryKey), 'Partner A (en items.capital)');

    await tapVisible(tester, api, AddEntryScreen.tableKey);
    expect(find.byKey(TablePicker.optionKey(partnerB)), findsOneWidget, reason: 'R10: the list stays whole');
    expect(find.byKey(TablePicker.optionKey(FakeApi.firstTableOf(itemNamed(api, 'Excavation')))), findsOneWidget);
  });

  testWidgets("R7: a contract's report opens Add entry on that contract's table", (tester) async {
    final api = await openHome(tester);
    final contract = api.addContract('project-0', 'Contractor A', itemName: 'Excavation', itemId: itemNamed(api, 'Excavation')['id']! as String);
    await openFromTheHome(tester, api, ItemReportScreen.contractPathOf('project-0', contract['id']! as String));

    expect(await addEntryFrom(tester, api, ItemReportScreen.addEntryKey), 'Contractor A (Excavation)');
  });

  testWidgets("R11: without recordPartnersEquity رأس المال's «إضافة قيد» is gray naming it, while Expenses' opens", (tester) async {
    final api = await openHome(tester, permissions: without('recordPartnersEquity'));
    await openCapital(tester, api);

    expect(isGray(tester, ItemReportScreen.addEntryKey), isTrue);
    expect(reasonOf(tester, ItemReportScreen.addEntryKey), 'en permissions.needs «en permissions.recordPartnersEquity»');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await openSide(tester, api, SummarySide.expenses);
    expect(isGray(tester, ItemReportsScreen.addEntryKey), isFalse);
  });

  testWidgets("R13: Expenses' «إضافة قيد» opens on the first expense table, and Revenue's on the first revenue table", (tester) async {
    final api = await openHome(tester);
    await openSide(tester, api, SummarySide.expenses);
    expect(await addEntryFrom(tester, api, ItemReportsScreen.addEntryKey), 'Excavation');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openSide(tester, api, SummarySide.revenue);
    expect(await addEntryFrom(tester, api, ItemReportsScreen.addEntryKey), 'Sales');
  });

  testWidgets("R11: without recordRevenue Revenue's «إضافة قيد» is gray naming it", (tester) async {
    final api = await openHome(tester, permissions: without('recordRevenue'));
    await openSide(tester, api, SummarySide.revenue);

    expect(isGray(tester, ItemReportsScreen.addEntryKey), isTrue);
    expect(reasonOf(tester, ItemReportsScreen.addEntryKey), 'en permissions.needs «en permissions.recordRevenue»');
  });

  testWidgets("R12: in a finished project رأس المال's and Expenses' «إضافة قيد» are gray, saying the project is finished", (tester) async {
    final api = await openHome(tester, status: 'finished');
    await openCapital(tester, api);
    expect(isGray(tester, ItemReportScreen.addEntryKey), isTrue);
    expect(reasonOf(tester, ItemReportScreen.addEntryKey), 'en projects.projectFinished');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await openSide(tester, api, SummarySide.expenses);
    expect(isGray(tester, ItemReportsScreen.addEntryKey), isTrue);
    expect(reasonOf(tester, ItemReportsScreen.addEntryKey), 'en projects.projectFinished');
  });

  testWidgets("R11, redix-api #106: with Partner A's table unticked for the person, «إضافة قيد» on رأس المال opens on Partner B's", (tester) async {
    final api = await openHome(tester, arrange: (api) => api.projects.single['unseenTables'] = [partnersOf(api).first]);
    await openCapital(tester, api);

    expect(await addEntryFrom(tester, api, ItemReportScreen.addEntryKey), 'Partner B (en items.capital)');
  });

  testWidgets('R11: with no table of the screen on offer, its «إضافة قيد» is gray saying the tables are stopped', (tester) async {
    final api = await openHome(tester, arrange: (api) => api.projects.single['unseenTables'] = partnersOf(api));
    await openCapital(tester, api);

    expect(isGray(tester, ItemReportScreen.addEntryKey), isTrue);
    expect(reasonOf(tester, ItemReportScreen.addEntryKey), 'en categories.disabled');
  });
}

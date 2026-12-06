// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/items_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/ui/search_line.dart';

import '../app_harness.dart';

/// UC-012, redix-api #196 R5, G12: Items, each side's items under their main category, those standing alone last, each with its tables, read only (redix-app #126).
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// Every item the API holds in the first project.
  List<Map<String, Object>> itemsHeld(FakeApi api) => [for (final line in api.categories['project-0']!) ...line['items']! as List<Map<String, Object>>];

  double top(WidgetTester tester, Key key) => tester.getTopLeft(find.byKey(key)).dy;

  /// A project with العظم (الحفر with دفان, الحديد) and التشطيب of its expenses, المبيعات of its revenue, مصروفات نثرية standing alone, and a contract of الحفر with
  /// مقاول الحفر; opened on Items by whoever shapes the structure.
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel, String alone, String contract})> openItems(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final bone = api.addCategory('project-0', 'العظم');
    final finishing = api.addCategory('project-0', 'التشطيب');
    final sales = api.addCategory('project-0', 'المبيعات', isRevenue: true);
    final digging = api.addItem(bone, 'الحفر', tables: ['دفان']);
    final steel = api.addItem(bone, 'الحديد');
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية');
    final contract = api.addContract('project-0', 'مقاول الحفر', itemName: 'الحفر', itemId: digging['id']! as String, value: 34000)['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.itemsKey('project-0'));
    return (
      api: api,
      bone: bone['id']! as String,
      finishing: finishing['id']! as String,
      sales: sales['id']! as String,
      digging: digging['id']! as String,
      steel: steel['id']! as String,
      alone: alone['id']! as String,
      contract: contract,
    );
  }

  Future<void> tap(WidgetTester tester, FakeApi api, Key key) => act(tester, api, () => tester.tap(find.byKey(key)));

  testWidgets('redix-api #196 R5: each side shows its items under their main category in the report\'s order, those standing alone last', (tester) async {
    final opened = await openItems(tester);

    expect(text(tester, ItemsScreen.groupNameKey(opened.bone)), 'العظم');
    expect(text(tester, ItemsScreen.groupNameKey('alone.false')), 'en categories.standsAlone');
    final order = [
      for (final key in [
        ItemsScreen.sideTitleKey(isRevenue: false),
        ItemsScreen.groupNameKey(opened.bone),
        ItemsScreen.itemKey(opened.digging),
        ItemsScreen.itemKey(opened.steel),
        ItemsScreen.groupNameKey(opened.finishing),
        ItemsScreen.groupNameKey('alone.false'),
        ItemsScreen.itemKey(opened.alone),
        ItemsScreen.sideTitleKey(isRevenue: true),
        ItemsScreen.groupNameKey(opened.sales),
      ])
        top(tester, key),
    ];
    expect(order, orderedEquals([...order]..sort()));
  });

  testWidgets('redix-api #196 R5: an item shows a chip for each of its tables, its contract by its contractor, and how many it has', (tester) async {
    final opened = await openItems(tester);
    final [first, second] = FakeApi.tableIdsOf(itemsHeld(opened.api).singleWhere((item) => item['id'] == opened.digging));

    expect([for (final id in [first, second, opened.contract]) text(tester, ItemsScreen.chipKey(id).label)], ['الحفر', 'دفان', 'مقاول الحفر']);
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.digging)), 'en reports.tablesCount 3');
  });

  testWidgets('a main category with no item says so, and a side with none at all too', (tester) async {
    final opened = await openItems(tester);

    expect(text(tester, ItemsScreen.noItemsKey(opened.finishing)), 'en categories.noItems');
    expect(text(tester, ItemsScreen.noItemsKey(opened.sales)), 'en categories.noItems');
    expect(find.byKey(ItemsScreen.emptySideKey(isRevenue: false)), findsNothing);
  });

  testWidgets('a search keeps the items whose name it matches', (tester) async {
    final opened = await openItems(tester);

    await tap(tester, opened.api, SearchIcons.searchKey);
    await act(tester, opened.api, () => tester.enterText(find.byKey(SearchLine.searchKey), 'الحديد'));

    expect(find.byKey(CategoriesScreen.itemNameKey(opened.steel)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.itemNameKey(opened.digging)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemNameKey(opened.alone)), findsNothing);
    expect(text(tester, ItemsScreen.emptySideKey(isRevenue: true)), 'en categories.empty');
  });

  testWidgets('redix-app #126 R1, R2: Items change nothing, for whoever shapes the structure too: no New item, no New table, no handle, no menu, and a chip opens nothing', (tester) async {
    final opened = await openItems(tester);
    final first = FakeApi.firstTableOf(itemsHeld(opened.api).singleWhere((item) => item['id'] == opened.digging));

    expectNothingToChange();
    expect(find.byType(ActionChip), findsNothing);
    await tap(tester, opened.api, ItemsScreen.chipKey(first));
    expect(find.byType(Dialog), findsNothing);
    expect(opened.api.sentStructureChanges, isEmpty);
  });
}

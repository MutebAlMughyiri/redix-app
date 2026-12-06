// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/ui/search_line.dart';

import '../app_harness.dart';

/// UC-012, redix-api #196 R4, G12: Main categories, each side's lines in the order its summary lists them - a main category, or an item standing alone.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// A project with العظم (الحفر, الحديد) and التشطيب of its expenses and المبيعات of its revenue, opened on Main categories.
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel})> openCategories(WidgetTester tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final bone = api.addCategory('project-0', 'العظم');
    final finishing = api.addCategory('project-0', 'التشطيب');
    final sales = api.addCategory('project-0', 'المبيعات', isRevenue: true);
    final digging = api.addItem(bone, 'الحفر', tables: ['دفان']);
    final steel = api.addItem(bone, 'الحديد');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    return (
      api: api,
      bone: bone['id'] as String,
      finishing: finishing['id'] as String,
      sales: sales['id'] as String,
      digging: digging['id'] as String,
      steel: steel['id'] as String,
    );
  }

  testWidgets('redix-api #196 R4: main categories show in order with how many items each holds, and no item of theirs', (tester) async {
    final opened = await openCategories(tester);

    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'العظم');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
    expect(find.byKey(CategoriesScreen.itemNameKey(opened.digging)), findsNothing);
  });

  testWidgets('redix-api #193 R19: the expenses come first and the revenue after them, each side under its heading, and one with nothing says so', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final rent = api.addCategory('project-0', 'الإيجارات', isRevenue: true)['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, CategoriesScreen.sideTitleKey(isRevenue: false)), 'en categories.sideExpenses');
    expect(text(tester, CategoriesScreen.sideTitleKey(isRevenue: true)), 'en categories.sideRevenue');
    expect(text(tester, CategoriesScreen.emptySideKey(isRevenue: false)), 'en categories.empty');
    expect(find.byKey(CategoriesScreen.emptySideKey(isRevenue: true)), findsNothing);
    final heights = [for (final key in [CategoriesScreen.sideTitleKey(isRevenue: false), CategoriesScreen.sideTitleKey(isRevenue: true), CategoriesScreen.cardKey(rent)]) tester.getTopLeft(find.byKey(key)).dy];
    expect(heights, [...heights]..sort());
  });

  testWidgets('a search keeps the lines whose name or whose item it matches', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(SearchIcons.searchKey)));
    await act(tester, opened.api, () => tester.enterText(find.byKey(SearchLine.searchKey), 'الحديد'));

    expect(find.byKey(CategoriesScreen.cardKey(opened.bone)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.cardKey(opened.finishing)), findsNothing);
    expect(text(tester, CategoriesScreen.emptySideKey(isRevenue: true)), 'en categories.empty');
  });

  testWidgets('redix-api #193 R19: an item standing alone is a row of its side, under its own name', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, CategoriesScreen.itemNameKey(alone)), 'مصروفات نثرية');
    expect(find.byKey(CategoriesScreen.categoryTileKey(alone)), findsNothing);
  });

  testWidgets('a list that cannot be read offers to try again', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    api.online = false;
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, ApiListBody.messageKey), 'en categories.loadFailed');
  });

  testWidgets('a project with no categories says so on each side', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    for (final isRevenue in [false, true]) {
      expect(text(tester, CategoriesScreen.emptySideKey(isRevenue: isRevenue)), 'en categories.empty');
    }
  });

  testWidgets('redix-app #126 R1, R2: Main categories change nothing, for whoever shapes the structure too: no New category, no handle, no menu, no swipe, and a tap opens nothing', (tester) async {
    final opened = await openCategories(tester);

    expectNothingToChange();
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryTileKey(opened.bone))));
    expect(find.byType(Dialog), findsNothing);
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('without the permission there is no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
    await openProject(tester, api);

    await showProjectSetting(tester, HomeScreen.categoriesKey('project-0'));
    expect(find.byKey(HomeScreen.categoriesKey('project-0')), findsNothing);
  });
}

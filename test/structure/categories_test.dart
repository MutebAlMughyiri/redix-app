// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/ui/search_line.dart';

import '../app_harness.dart';

/// UC-012, redix-api #196 R4, G12: Main categories, each side's lines in the order its summary lists them - a main category, or an item standing alone.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// The id the API gave the row named [name] among [rows].
  String idNamed(List<Map<String, Object>> rows, String name) => rows.singleWhere((row) => row['name'] == name)['id']! as String;

  /// A project with العظم (الحفر, الحديد) and التشطيب of its expenses and المبيعات of its revenue, opened on Main categories.
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel})> openCategories(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
  }) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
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

  /// Opens the menu of the item [itemId] and chooses the entry keyed [entry] in it.
  Future<void> choose(WidgetTester tester, FakeApi api, String itemId, Key entry) async {
    await tester.ensureVisible(find.byKey(CategoriesScreen.itemMenuKey(itemId)));
    await tester.pumpAndSettle();
    await chooseFromMenu(tester, api, CategoriesScreen.itemMenuKey(itemId), entry);
  }

  Future<void> save(WidgetTester tester, FakeApi api, String name) => act(tester, api, () async {
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), name);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  Future<void> drag(WidgetTester tester, FakeApi api, Key handle, double by) => act(tester, api, () async {
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(handle)));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(Offset(0, by));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
  });

  testWidgets('redix-api #196 R4: main categories show in order with how many items each holds, and no item of theirs', (tester) async {
    final opened = await openCategories(tester);

    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'العظم');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
    expect(find.byKey(CategoriesScreen.itemNameKey(opened.digging)), findsNothing);
  });

  testWidgets('a new category joins the list', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addCategoryKey)));
    await save(tester, opened.api, 'الملاحق');

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/categories');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الملاحق', 'isRevenue': false});
    expect(text(tester, CategoriesScreen.categoryNameKey(idNamed(opened.api.categories['project-0']!, 'الملاحق'))), 'الملاحق');
    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
  });

  testWidgets('redix-api #193 R19: a new category is of the side chosen, and joins that side', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addCategoryKey)));
    expect(tester.widget<SegmentedButton<bool>>(find.byKey(CategoriesScreen.sideChoiceKey)).selected, {false});
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    await save(tester, opened.api, 'الإيجارات');

    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الإيجارات', 'isRevenue': true});
    final added = CategoriesScreen.cardKey(idNamed(opened.api.categories['project-0']!, 'الإيجارات'));
    await tester.ensureVisible(find.byKey(added));
    expect(tester.getTopLeft(find.byKey(added)).dy, greaterThan(tester.getTopLeft(find.byKey(CategoriesScreen.sideTitleKey(isRevenue: true))).dy));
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

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addCategoryKey)));
    await save(tester, opened.api, ' ');

    expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('redix-api #193 R19: a category with no item is deleted by a swipe; one with items stays, and says why', (tester) async {
    final opened = await openCategories(tester);

    await swipeToRemove(tester, opened.api, CategoriesScreen.cardKey(opened.finishing));
    expect(opened.api.sentStructureChanges.single.$1, 'DELETE /projects/project-0/categories/${opened.finishing}');
    expect(find.byKey(CategoriesScreen.cardKey(opened.finishing)), findsNothing);

    opened.api.structureAnswer = (status: 409, code: 'categoryHasItems');
    await swipeToRemove(tester, opened.api, CategoriesScreen.cardKey(opened.bone));
    expect(text(tester, messageKeyOf('categories.categoryHasItems').label), 'en categories.categoryHasItems');
    expect(find.byKey(CategoriesScreen.cardKey(opened.bone)), findsOneWidget);
  });

  testWidgets('redix-api #193 R19: an item standing alone is a row of its side, with its menu, and never swipes away', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, CategoriesScreen.itemNameKey(alone)), 'مصروفات نثرية');
    expect(find.byKey(CategoriesScreen.itemMenuKey(alone)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.categoryTileKey(alone)), findsNothing);
    expect(find.byKey(CategoriesScreen.cardKey(alone).bar), findsNothing);
  });

  testWidgets('a category is renamed, starting from its name', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.renameCategoryKey(opened.bone))));
    expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'العظم');
    await save(tester, opened.api, 'الهيكل');
    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'الهيكل');
    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/categories/${opened.bone}');
  });

  testWidgets('redix-api findings row 415: a refused order goes back to the order the API holds, read once', (tester) async {
    final opened = await openCategories(tester);
    opened.api
      ..structureAnswer = (status: 409, code: 'refused')
      ..sentReads.clear();

    await drag(tester, opened.api, CategoriesScreen.categoryHandleKey(opened.bone), 200);

    expect(opened.api.sentReads.where((path) => path == '/projects/project-0/categories'), hasLength(1));
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
  });

  testWidgets('AC-39.1: dragging a category sends the new order and it stays', (tester) async {
    final opened = await openCategories(tester);

    await drag(tester, opened.api, CategoriesScreen.categoryHandleKey(opened.bone), 200);

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/categories/reorder');
    expect(opened.api.sentStructureChanges.single.$2, {'ids': [opened.finishing, opened.bone]}, reason: 'the order of its side alone (redix-api #193, R19)');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy));
  });

  testWidgets('a refused order goes back to what the API holds, and says why', (tester) async {
    final opened = await openCategories(tester);
    opened.api.structureAnswer = (status: 400, code: 'invalidOrder');

    await drag(tester, opened.api, CategoriesScreen.categoryHandleKey(opened.bone), 200);

    expect(text(tester, messageKeyOf('categories.invalidOrder').label), 'en categories.invalidOrder');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
  });

  testWidgets('an order lost with the network goes back too', (tester) async {
    final opened = await openCategories(tester);
    opened.api.online = false;

    await drag(tester, opened.api, CategoriesScreen.categoryHandleKey(opened.bone), 200);

    expect(text(tester, messageKeyOf('categories.noConnection').label), 'en categories.noConnection');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
  });

  testWidgets('a category is disabled and enabled, and says so', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.disableCategoryKey(opened.bone))));
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.disabled');
    expect(find.byKey(CategoriesScreen.disableCategoryKey(opened.bone)), findsNothing);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.enableCategoryKey(opened.bone))));
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
  });

  testWidgets('a refused disable shows why', (tester) async {
    final opened = await openCategories(tester);
    opened.api.structureAnswer = (status: 409, code: 'projectFinished');

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.disableCategoryKey(opened.bone))));

    expect(text(tester, messageKeyOf('categories.projectFinished').label), 'en categories.projectFinished');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
  });

  testWidgets('FR-38, redix-api #193 R21: an item changes side from its menu, starting from the one it is on', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    await choose(tester, api, alone, CategoriesScreen.changeSideKey);
    expect(tester.widget<SegmentedButton<bool>>(find.byKey(CategoriesScreen.sideChoiceKey)).selected, {false});
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/$alone/side');
    expect(api.sentStructureChanges.single.$2, {'type': 'revenue'});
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

  testWidgets('a finished project shows its structure with nothing to change', (tester) async {
    final opened = await openCategories(tester, status: 'finished');

    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'العظم');
    expect(isEnabled(tester, CategoriesScreen.addCategoryKey), isFalse);
    expect(find.byKey(CategoriesScreen.hintKey), findsNothing);
    expect(find.byKey(CategoriesScreen.categoryHandleKey(opened.bone)), findsNothing);
    expect(find.byKey(CategoriesScreen.cardKey(opened.bone).bar), findsNothing);
    expect(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone)), findsNothing);
  });

  testWidgets('without the permission there is no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
    await openProject(tester, api);

    await showProjectSetting(tester, HomeScreen.categoriesKey('project-0'));
    expect(find.byKey(HomeScreen.categoriesKey('project-0')), findsNothing);
  });
}

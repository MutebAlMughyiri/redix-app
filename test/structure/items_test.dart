// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/items_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/ui/search_line.dart';

import '../app_harness.dart';

/// UC-012, redix-api #196 R1, R5, G12: Items, each side's items under their main category, those standing alone last, each with its tables; and New item.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// Every item the API holds in the first project.
  List<Map<String, Object>> itemsHeld(FakeApi api) => [for (final line in api.categories['project-0']!) ...line['items']! as List<Map<String, Object>>];

  double top(WidgetTester tester, Key key) => tester.getTopLeft(find.byKey(key)).dy;

  /// A project with العظم (الحفر with دفان, الحديد) and التشطيب of its expenses, المبيعات of its revenue, مصروفات نثرية standing alone, and a contract of الحفر with
  /// مقاول الحفر; opened on Items by whoever holds [permissions].
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel, String alone, String contract})> openItems(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
  }) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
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

  /// Chooses [option] in the drop-down keyed [field].
  Future<void> pick(WidgetTester tester, FakeApi api, Key field, Key option) async {
    await tap(tester, api, field);
    await act(tester, api, () => tester.tap(find.byKey(option.label).hitTestable()));
  }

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
    expect(text(tester, ItemsScreen.newTableKey(opened.digging).label), 'en tables.new');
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

  testWidgets('redix-api #196 R1: New item sends its name, its side and its main category, with no table, and it joins its category', (tester) async {
    final opened = await openItems(tester);

    await tap(tester, opened.api, ItemsScreen.addKey);
    expect(text(tester, ChangeDialog.titleKey), 'en items.new');
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'الدرج');
    await pick(tester, opened.api, CategoriesScreen.categoryChoiceKey, CategoriesScreen.categoryOptionKey(opened.finishing));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الدرج', 'type': 'expenses', 'categoryId': opened.finishing});
    final added = itemsHeld(opened.api).singleWhere((item) => item['name'] == 'الدرج')['id']! as String;
    expect(text(tester, CategoriesScreen.itemDetailsKey(added)), 'en reports.tablesCount 0');
    expect(find.byKey(ItemsScreen.noItemsKey(opened.finishing)), findsNothing);
  });

  testWidgets('redix-api #196 R1, G12: an item of the side chosen stands alone unless a main category of that side is chosen, and a side changed starts it alone again', (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.addKey);
    await pick(tester, opened.api, CategoriesScreen.categoryChoiceKey, CategoriesScreen.categoryOptionKey(opened.bone));

    await tap(tester, opened.api, CategoriesScreen.sideKey(isRevenue: true));
    await tap(tester, opened.api, CategoriesScreen.categoryChoiceKey);
    expect(find.byKey(CategoriesScreen.categoryOptionKey(opened.bone)), findsNothing, reason: 'the expenses are the other side');
    expect(find.byKey(CategoriesScreen.categoryOptionKey(opened.sales)), findsWidgets);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryOptionKey('').label).hitTestable()));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'الإيجار');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الإيجار', 'type': 'revenue'});
  });

  testWidgets("redix-api #107 R2: an item's name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.addKey);

    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), ' ');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('an item is renamed from its menu, starting from its name', (tester) async {
    final opened = await openItems(tester);

    await chooseFromMenu(tester, opened.api, CategoriesScreen.itemMenuKey(opened.digging), CategoriesScreen.renameItemKey);
    expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'الحفر');
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'بند الحفر');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.digging}');
    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'بند الحفر');
  });

  testWidgets('redix-api #193 R19: an item moves into another main category of its side, or stands alone', (tester) async {
    final opened = await openItems(tester);

    await chooseFromMenu(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel), CategoriesScreen.moveItemKey);
    expect(tester.widget<DropdownButtonFormField<String>>(find.byKey(CategoriesScreen.categoryChoiceKey)).initialValue, opened.bone);
    await pick(tester, opened.api, CategoriesScreen.categoryChoiceKey, CategoriesScreen.categoryOptionKey(opened.finishing));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/category');
    expect(opened.api.sentStructureChanges.single.$2, {'categoryId': opened.finishing});
    expect(top(tester, ItemsScreen.itemKey(opened.steel)), greaterThan(top(tester, ItemsScreen.groupNameKey(opened.finishing))));
  });

  testWidgets('dragging an item sends the new order of its main category', (tester) async {
    final opened = await openItems(tester);

    await act(tester, opened.api, () async {
      final gesture = await tester.startGesture(tester.getCenter(find.byKey(CategoriesScreen.itemHandleKey(opened.digging))));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(Offset(0, top(tester, ItemsScreen.itemKey(opened.steel)) - top(tester, ItemsScreen.itemKey(opened.digging)) + tester.getSize(find.byKey(ItemsScreen.itemKey(opened.steel))).height + 20));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
    });

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/categories/${opened.bone}/items/reorder');
    expect(opened.api.sentStructureChanges.single.$2, {'ids': [opened.steel, opened.digging]});
  });

  testWidgets('redix-api #196 G12: an item standing alone has no handle here, its order being its line\'s', (tester) async {
    final opened = await openItems(tester);

    expect(find.byKey(CategoriesScreen.itemHandleKey(opened.alone)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemHandleKey(opened.digging)), findsOneWidget);
  });

  testWidgets('AC-05.3: an item is disabled and enabled, never deleted', (tester) async {
    final opened = await openItems(tester);

    await chooseFromMenu(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel), CategoriesScreen.disableItemKey);
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.steel}/disable');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.disabled');

    await chooseFromMenu(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel), CategoriesScreen.enableItemKey);
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en reports.tablesCount 1');
  });

  testWidgets('AC-46.9: an item chooses from its menu whether its sheet calculates a percentage for each table, and the menu shows the choice', (tester) async {
    final opened = await openItems(tester);

    await tap(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel));
    expect(tester.widget<CheckedPopupMenuItem<VoidCallback>>(find.byKey(CategoriesScreen.tablePercentagesKey)).checked, isFalse);
    await tap(tester, opened.api, CategoriesScreen.tablePercentagesKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/table-percentages');
    expect(opened.api.sentStructureChanges.single.$2, {'isOn': true});
    await tap(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel));
    expect(tester.widget<CheckedPopupMenuItem<VoidCallback>>(find.byKey(CategoriesScreen.tablePercentagesKey)).checked, isTrue);
  });

  testWidgets('an item with entries keeps its side, and the dialog says why', (tester) async {
    final opened = await openItems(tester);
    opened.api.structureAnswer = (status: 409, code: 'itemHasEntries');

    await chooseFromMenu(tester, opened.api, CategoriesScreen.itemMenuKey(opened.steel), CategoriesScreen.changeSideKey);
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en categories.itemHasEntries');
  });

  testWidgets('redix-api #193 D29: whoever does not keep the settings finds a contract\'s chip gray, and a table\'s open', (tester) async {
    final opened = await openItems(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'manageSettings') permission]);
    final first = FakeApi.firstTableOf(itemsHeld(opened.api).singleWhere((item) => item['id'] == opened.digging));

    expect(tester.widget<ActionChip>(find.byKey(ItemsScreen.chipKey(opened.contract))).onPressed, isNull);
    expect(tester.widget<ActionChip>(find.byKey(ItemsScreen.chipKey(first))).onPressed, isNotNull);
  });

  testWidgets('a finished project shows its items with nothing to change: New item gray, no New table, no handle, no menu, chips that open nothing', (tester) async {
    final opened = await openItems(tester, status: 'finished');
    final first = FakeApi.firstTableOf(itemsHeld(opened.api).singleWhere((item) => item['id'] == opened.digging));

    expect(isEnabled(tester, ItemsScreen.addKey), isFalse);
    expect(find.byKey(ItemsScreen.newTableKey(opened.digging)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemHandleKey(opened.digging)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemMenuKey(opened.digging)), findsNothing);
    expect(tester.widget<ActionChip>(find.byKey(ItemsScreen.chipKey(first))).onPressed, isNull);
  });
}

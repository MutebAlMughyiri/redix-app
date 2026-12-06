// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/items_screen.dart';
import 'package:redix/structure/table_dialog.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/words/word_fill.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// [manager] standing on Items.
Future<void> onItems(PatrolIntegrationTester $, Person manager) => $.fromTheHome(manager, HomeScreen.itemsKey(manager.projectId));

/// What the line under the item [id] says.
String detailsOf(PatrolIntegrationTester $, String id) => $.tester.widget<Text>(find.byKey(CategoriesScreen.itemDetailsKey(id))).data!;

/// A new manager, a new main category of theirs and a new item in it, standing on it.
Future<({Person manager, String category, String item})> onNewItem(PatrolIntegrationTester $) async {
  final manager = await Given.manager();
  final category = await Given.category(manager, 'Category ${Given.unique()}');
  final item = await Given.item(manager, category, 'Item ${Given.unique()}');
  await onItems($, manager);
  await $.goTo($(CategoriesScreen.itemNameKey(item)));
  return (manager: manager, category: category, item: item);
}

void main() {
  phoneClass('Items (UC-012)', () {
    phoneCase('redix-api #196 R1, R3: an item is added in its main category, then a table ticking a column, and a contract', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'Category ${Given.unique()}');
      final painter = await Given.supplier(manager, name: 'مقاول الدهان');
      final quantity = (await Given.columnNamed(manager, 'العدد'))['id'] as String;
      await onItems($, manager);
      await $.tapOn(ItemsScreen.addKey);
      await $(OneFieldDialog.fieldKey).enterText('الدهان');
      await $.tapOn(CategoriesScreen.categoryChoiceKey);
      await $.tester.tap(find.byKey(CategoriesScreen.categoryOptionKey(category).label).hitTestable());
      await $.pumpAndSettle();
      await $.tapOn(ChangeDialog.saveKey);
      final id = await $.idOf('categories.itemName.', () => Given.itemNamed(manager, 'الدهان'));
      expect(detailsOf($, id), $.words.reportsTablesCount.fill(['0']));
      await $.tapOn(ItemsScreen.newTableKey(id));
      await $.fill(TableDialog.nameKey, 'مواد');
      await $.tapOn(TableDialog.inTableKey(quantity));
      await $.picture('table');
      await $.tapOn(ChangeDialog.saveKey);
      await $.until(() => detailsOf($, id) == $.words.reportsTablesCount.fill(['1']));
      await $.tapOn(ItemsScreen.newTableKey(id));
      await $.tapOn(TableDialog.contractKey);
      await $.tapOn(TableDialog.contractorKey);
      await $.tapOn(SupplierPicker.rowKey(painter));
      await $.fill(TableDialog.valueKey, '1000');
      await $.tapOn(ChangeDialog.saveKey);
      await $.until(() => detailsOf($, id) == $.words.reportsTablesCount.fill(['2']));
      await $.goTo($(ItemsScreen.chipKey(await Given.tableNamed(manager, id, 'مواد'))));
      await Given.tableNamed(manager, id, 'مقاول الدهان');
      await $.picture('items');
    });

    phoneCase('redix-api #193 R21: an item in no category changes side from its menu, starting from the one it is on', ($) async {
      final manager = await Given.manager();
      final item = await Given.item(manager, '', 'Item ${Given.unique()}');
      await onItems($, manager);
      await $.goTo($(CategoriesScreen.itemNameKey(item)));
      await $.menuChoice(CategoriesScreen.itemMenuKey(item), CategoriesScreen.changeSideKey);
      await $.reach($(CategoriesScreen.sideChoiceKey));
      expect($.tester.widget<SegmentedButton<bool>>(find.byKey(CategoriesScreen.sideChoiceKey)).selected, {false});
      await $.tapOn(CategoriesScreen.sideKey(isRevenue: true));
      await $(ChangeDialog.saveKey).tap();
      await $.until(() => find.byKey(ChangeDialog.dialogKey).evaluate().isEmpty);
      await $.goTo($(CategoriesScreen.itemNameKey(item)));
      expect($.topOf(CategoriesScreen.itemNameKey(item)), greaterThan($.topOf(CategoriesScreen.sideTitleKey(isRevenue: true))));
    });

    phoneCase('AC-05.3: Disable takes it out of use', ($) async {
      final made = await onNewItem($);
      await $.menuChoice(CategoriesScreen.itemMenuKey(made.item), CategoriesScreen.disableItemKey);
      await $.until(() => detailsOf($, made.item).contains($.words.categoriesDisabled));
      expect(detailsOf($, made.item), contains($.words.categoriesDisabled));
    });

    phoneCase('redix-api #196 R5: an item shows how many tables it has, and a chip for each', ($) async {
      final made = await onNewItem($);
      expect(detailsOf($, made.item), $.words.reportsTablesCount.fill(['1']));
      expect($(keyedBy(ItemsScreen.chipKey)), findsWidgets);
    });

    phoneCase('dragging an item orders its main category', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'Category ${Given.unique()}');
      final first = await Given.item(manager, category, 'First ${Given.unique()}');
      final second = await Given.item(manager, category, 'Second ${Given.unique()}');
      await onItems($, manager);
      await $.goTo($(ItemsScreen.itemKey(second)));
      expect($.topOf(CategoriesScreen.itemNameKey(first)), lessThan($.topOf(CategoriesScreen.itemNameKey(second))));
      await $.dragDown(CategoriesScreen.itemHandleKey(first), distance: 2 * ($.topOf(ItemsScreen.itemKey(second)) - $.topOf(ItemsScreen.itemKey(first))) + 20);
      await $.until(() => $.topOf(CategoriesScreen.itemNameKey(first)) > $.topOf(CategoriesScreen.itemNameKey(second)));
      expect($.topOf(CategoriesScreen.itemNameKey(first)), greaterThan($.topOf(CategoriesScreen.itemNameKey(second))));
    });

    phoneCase('AC-05.3: Enable brings it back', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'Category ${Given.unique()}');
      final item = await Given.item(manager, category, 'Item ${Given.unique()}');
      await Given.itemDisabled(manager, item);
      await onItems($, manager);
      await $.goTo($(CategoriesScreen.itemNameKey(item)));
      await $.menuChoice(CategoriesScreen.itemMenuKey(item), CategoriesScreen.enableItemKey);
      await $.until(() => !detailsOf($, item).contains($.words.categoriesDisabled));
      expect(detailsOf($, item), isNot(contains($.words.categoriesDisabled)));
    });

    phoneCase('AC-05.3: an item has no delete', ($) async {
      final made = await onNewItem($);
      await $.tapOn(CategoriesScreen.itemMenuKey(made.item));
      await $.reach($(CategoriesScreen.disableItemKey));
    });

    phoneCase('an item with entries keeps its side, and the dialog says why', ($) async {
      final manager = await Given.manager();
      await Given.entry(manager);
      final table = await Given.firstPurchaseTable(manager);
      await onItems($, manager);
      await $.goTo($(CategoriesScreen.itemNameKey(table.itemId)));
      await $.menuChoice(CategoriesScreen.itemMenuKey(table.itemId), CategoriesScreen.changeSideKey);
      await $.tapOn(CategoriesScreen.sideKey(isRevenue: true));
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.categoriesItemHasEntries);
    });

    phoneCase('a refused name stays in its dialog, with why', ($) async {
      final made = await onNewItem($);
      await $.menuChoice(CategoriesScreen.itemMenuKey(made.item), CategoriesScreen.renameItemKey);
      await $.saveName(' ');
      await $.says(ChangeDialog.messageKey, $.words.categoriesInvalidName);
      expect($(OneFieldDialog.fieldKey), findsOneWidget);
    });

    phoneCase('AC-05.3: a disabled item is not offered in Add entry', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      await Given.itemDisabled(manager, table.itemId);
      await $.fromTheHome(manager, HomeScreen.addEntryKey(manager.projectId));
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(table.tableId)), findsNothing);
    });
  });
}

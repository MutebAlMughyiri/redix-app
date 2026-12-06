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
    phoneCase('redix-api #196 R5: an item shows how many tables it has, and a chip for each', ($) async {
      final made = await onNewItem($);
      expect(detailsOf($, made.item), $.words.reportsTablesCount.fill(['1']));
      expect($(keyedBy(ItemsScreen.chipKey)), findsWidgets);
    });

    phoneCase('redix-app #126 R1, R2: Items change nothing: no New item, no New table, no handle, no menu, and a chip opens nothing', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      final table = await Given.firstPurchaseTable(manager);
      await onItems($, manager);
      await $.goTo($(ItemsScreen.chipKey(table.tableId)));
      expectNothingToChange();
      await $.picture('items');
      await $.tapOn(ItemsScreen.chipKey(table.tableId));
      expect($(Dialog), findsNothing);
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

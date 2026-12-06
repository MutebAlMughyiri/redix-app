// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/item_tables_screen.dart';
import 'package:redix/structure/items_screen.dart';
import 'package:redix/structure/table_dialog.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// [manager] standing on the tables of [itemId], from its menu on Items.
Future<void> onTables(PatrolIntegrationTester $, Person manager, String itemId) async {
  await $.fromTheHome(manager, HomeScreen.itemsKey(manager.projectId));
  await $.goTo($(ItemsScreen.itemKey(itemId)));
  await $.menuChoice(CategoriesScreen.itemMenuKey(itemId), CategoriesScreen.tablesKey);
  await $.reach($(ItemTablesScreen.hintKey));
}

/// A new manager with a new item of one table named as it, in a new category.
Future<({Person manager, String category, String item, String itemName})> newItem() async {
  final manager = await Given.manager(project: 'مشروع B');
  final category = await Given.category(manager, 'Category ${Given.unique()}');
  final itemName = 'البلاط ${Given.unique()}';
  return (manager: manager, category: category, item: await Given.item(manager, category, itemName), itemName: itemName);
}

/// The table's dialog showing now.
extension on PatrolIntegrationTester {
  /// Types [name] into it and saves it.
  Future<void> saveTable(String name) async {
    await fill(TableDialog.nameKey, name);
    await tapOn(ChangeDialog.saveKey);
  }
}

void main() {
  phoneClass('An item\'s tables (UC-012)', () {
    phoneCase('redix-api #196 R3, G10: a table is added with its name, on the columns offered first', ($) async {
      final made = await newItem();
      await onTables($, made.manager, made.item);
      await $.tapOn(ItemTablesScreen.addKey);
      await $.saveTable('دفعات العظم');
      await $.idOf('tables.name.', () => Given.tableNamed(made.manager, made.item, 'دفعات العظم'));
      await $.picture('tables');
    });

    phoneCase('redix-api #102, #119: a swipe removes a table once confirmed in its row', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      await onTables($, made.manager, made.item);
      await $.swipeAway(ItemTablesScreen.rowKey(table));
      expect($(ConfirmDialog.dialogKey), findsNothing);
      await $.gone($(ItemTablesScreen.tableNameKey(table)));
    });

    phoneCase('AC-46.8: an item lists every table its sheet prints', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      await onTables($, made.manager, made.item);
      await $.idOf('tables.name.', () => Given.tableNamed(made.manager, made.item, made.itemName));
      await $.says(ItemTablesScreen.tableNameKey(table), 'الجلاي');
    });

    phoneCase('redix-api #196 R3: a table is renamed from its menu, which opens it on its name', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      await onTables($, made.manager, made.item);
      await $.menuChoice(ItemTablesScreen.menuKey(table), ItemTablesScreen.editKey);
      await $.reach($(TableDialog.nameKey));
      expect($.typed(TableDialog.nameKey), 'الجلاي');
      await $.saveTable('السيراميك');
      await $.says(ItemTablesScreen.tableNameKey(table), 'السيراميك');
    });

    phoneCase('AC-46.8: dragging sends the order of every table, and it stays', ($) async {
      final made = await newItem();
      final first = await Given.table(made.manager, made.item, 'الأولى');
      final second = await Given.table(made.manager, made.item, 'الثانية');
      await onTables($, made.manager, made.item);
      await $.goTo($(ItemTablesScreen.tableNameKey(second)));
      expect($.topOf(ItemTablesScreen.tableNameKey(first)), lessThan($.topOf(ItemTablesScreen.tableNameKey(second))));
      await $.dragDown(ItemTablesScreen.handleKey(first), distance: 100);
      await $.until(() => $.topOf(ItemTablesScreen.tableNameKey(first)) > $.topOf(ItemTablesScreen.tableNameKey(second)));
      expect($.topOf(ItemTablesScreen.tableNameKey(first)), greaterThan($.topOf(ItemTablesScreen.tableNameKey(second))));
    });

    phoneCase('a table added here is offered in إضافة قيد and takes a purchase', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      final account = await Given.account(made.manager);
      await $.onAddEntry(made.manager);
      await $.pickTable(table, search: 'الجلاي');
      await $.chooseANewSupplier(made.manager);
      await $.fillAmount('250');
      await $.choosePayment(made.manager, account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('redix-api #193 R24: a table becomes a contract in its dialog, and says what remains of it', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      final contractor = await Given.supplier(made.manager, name: 'مقاول الجلي');
      await onTables($, made.manager, made.item);
      await $.menuChoice(ItemTablesScreen.menuKey(table), ItemTablesScreen.editKey);
      await $.tapOn(TableDialog.contractKey);
      await $.tapOn(TableDialog.contractorKey);
      await $.tapOn(SupplierPicker.rowKey(contractor));
      await $.fill(TableDialog.valueKey, '1000');
      await $.picture('table-contract');
      await $.tapOn(ChangeDialog.saveKey);
      await $.says(ItemTablesScreen.tableNameKey(table), 'مقاول الجلي');
      await $.saysContaining(ItemTablesScreen.detailsKey(table), '1,000.00');
    });

    phoneCase('redix-api #193 D29: a contract does not swipe for whoever does not keep the settings', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager, permissions: [Permission.manageStructure]);
      await onTables($, member, contract.itemId);
      await $.reach($(ItemTablesScreen.tableNameKey(contract.id)));
      expect($(ItemTablesScreen.rowKey(contract.id).swipe), findsNothing);
      expect($(ItemTablesScreen.rowKey(contract.id).bar), findsNothing);
    });

    phoneCase('redix-api #193 G16: a table holding entries comes back, and the refusal says why', ($) async {
      final made = await newItem();
      final table = await Given.table(made.manager, made.item, 'الجلاي');
      await Given.entry(made.manager, itemId: made.item, tableId: table);
      await onTables($, made.manager, made.item);
      await $.swipeAway(ItemTablesScreen.rowKey(table));
      await $.messageSays('categories.tableHasEntries', $.words.categoriesTableHasEntries);
      await $.reach($(ItemTablesScreen.tableNameKey(table)));
    });

    phoneCase('AC-46.8: a refused order goes back and says why', ($) async {
      final made = await newItem();
      final first = await Given.table(made.manager, made.item, 'الأولى');
      final second = await Given.table(made.manager, made.item, 'الثانية');
      await onTables($, made.manager, made.item);
      await $.goTo($(ItemTablesScreen.tableNameKey(second)));
      final top = $.topOf(ItemTablesScreen.tableNameKey(first));
      await Pc.cutNetwork();
      await $.dragDown(ItemTablesScreen.handleKey(first), distance: 100);
      await $.messageSays('categories.noConnection', $.words.categoriesNoConnection);
      await $.until(() => $.topOf(ItemTablesScreen.tableNameKey(first)) == top);
      expect($.topOf(ItemTablesScreen.tableNameKey(first)), top);
    });
  });
}

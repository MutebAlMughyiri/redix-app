// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/item_tables_screen.dart';
import 'package:redix/structure/table_dialog.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// AC-46.8, redix-api #193 R22, R30, G16, #196 R3: an item's Tables, every table its sheet prints in order, each opening its dialog.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// The id the API gave the row named [name] among [rows].
  String idNamed(List<Map<String, Object>> rows, String name) => rows.singleWhere((row) => row['name'] == name)['id']! as String;

  Future<void> drag(WidgetTester tester, FakeApi api, Key handle, double by) => act(tester, api, () async {
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(handle)));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(Offset(0, by));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
  });

  /// Opens Items and the tables of [item] from its menu.
  Future<void> openTablesOf(WidgetTester tester, FakeApi api, Map<String, Object> item) async {
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.itemsKey('project-0'));
    await chooseFromMenu(tester, api, CategoriesScreen.itemMenuKey(item['id']! as String), CategoriesScreen.tablesKey);
  }

  /// A project whose item الحفر holds مواد and دفان and a contract with مقاول الحفر, opened as far as its tables, by whoever holds [permissions].
  Future<({FakeApi api, String item, String first, List<String> ids, String contract})> openTables(WidgetTester tester, {List<String> permissions = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    final item = api.addItem(api.addCategory('project-0', 'العظم'), 'الحفر', tables: ['مواد', 'دفان']);
    final itemId = item['id']! as String;
    final contract = api.addContract('project-0', 'مقاول الحفر', itemName: 'الحفر', itemId: itemId, value: 34000, paid: 10000)['id']! as String;
    await openTablesOf(tester, api, item);
    final [first, ...ids] = FakeApi.tableIdsOf(item);
    return (api: api, item: itemId, first: first, ids: ids, contract: contract);
  }

  testWidgets("AC-46.8, redix-api #193 R22, R30: an item lists every table its sheet prints, each with its entries, one without a name by its item's, and a contract with what remains of it (R32)", (tester) async {
    final opened = await openTables(tester);

    expect(text(tester, ItemTablesScreen.tableNameKey(opened.first)), 'الحفر');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.first)), 'en reports.entriesCount 0');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.contract)), 'مقاول الحفر');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.contract)), 'en tables.isContract · en contracts.remaining 24,000.00 · en reports.entriesCount 0');
    for (final id in [opened.first, ...opened.ids, opened.contract]) {
      expect(find.byKey(ItemTablesScreen.rowKey(id).swipe), findsOneWidget);
      expect(find.byKey(ItemTablesScreen.menuKey(id)), findsOneWidget);
    }
  });

  testWidgets('redix-api #193 D29: whoever does not keep the settings neither swipes a contract away nor changes it, and its menu says what it needs', (tester) async {
    final opened = await openTables(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'manageSettings') permission]);

    expect(find.byKey(ItemTablesScreen.rowKey(opened.contract).swipe), findsNothing);
    expect(find.byKey(ItemTablesScreen.rowKey(opened.first).swipe), findsOneWidget);
    await act(tester, opened.api, () => tester.tap(find.byKey(ItemTablesScreen.menuKey(opened.contract))));
    expect(tester.widget<PopupMenuItem<VoidCallback>>(find.byKey(ItemTablesScreen.editKey)).enabled, isFalse);
  });

  testWidgets('a table added here is offered in إضافة قيد as its table and sheet, and takes a purchase', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final item = api.addItem(api.addCategory('project-0', 'تكلفة العظم'), 'دفعات العظم');
    final method = api.addPaymentMethod('project-0', 'تحويل');
    api.addAccount('project-0', 'حساب المؤسسة', isMine: true);
    api.newTableTicks = [
      for (final column in api.columnsAt(FakeApi.columnsPathOf('project-0', item['id']! as String))) {'columnId': column['id']!, 'isRequired': column['isRequired']!},
    ];
    await openTablesOf(tester, api, item);

    await act(tester, api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await tester.enterText(find.byKey(TableDialog.nameKey), 'الجلاي');
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
    final added = FakeApi.tableIdsOf(item).last;
    for (var back = 0; back < 2; back++) {
      await act(tester, api, () => tester.pageBack());
    }
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));
    await act(tester, api, () => tester.tap(find.byKey(TablePicker.optionKey(added))));

    expect(tester.widget<TablePicker>(find.byKey(AddEntryScreen.tableKey)).chosen.label, 'الجلاي (دفعات العظم)');
    await chooseMovement(tester, api, MovementType.plus);
    await tester.ensureVisible(find.byKey(AddEntryScreen.amountKey));
    await tester.enterText(find.byKey(AddEntryScreen.amountKey), '500');
    await tester.ensureVisible(find.byKey(PaymentMethodField.paymentMethodKey(method['id']! as String)));
    await act(tester, api, () => tester.tap(find.byKey(PaymentMethodField.paymentMethodKey(method['id']! as String))));
    await tester.ensureVisible(find.byKey(AddEntryScreen.draftKey));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.draftKey)));

    final sent = api.sentEntries.single;
    expect((sent['itemId'], sent['tableId'], sent['amount']), (item['id'], added, 500));
  });

  testWidgets('redix-api #196 R3: a table is added here, and renamed from its menu, which opens it on its name', (tester) async {
    final opened = await openTables(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await tester.enterText(find.byKey(TableDialog.nameKey), 'أسمنت');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.item}/tables');
    expect(text(tester, ItemTablesScreen.tableNameKey(idNamed(opened.api.tablesOf('project-0', opened.item), 'أسمنت'))), 'أسمنت');

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(TableDialog.nameKey)).controller!.text, 'مواد');
    await tester.enterText(find.byKey(TableDialog.nameKey), 'مواد بناء');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
    expect(opened.api.sentStructureChanges.last.$1, 'PUT /projects/project-0/items/${opened.item}/tables/${opened.ids[0]}');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'مواد بناء');
  });

  testWidgets("redix-api #193 R30: a table saved without a name shows its item's", (tester) async {
    final opened = await openTables(tester);

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.editKey);
    await tester.enterText(find.byKey(TableDialog.nameKey), '');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'الحفر');
  });

  testWidgets('redix-api #193 D30: a contract whose change the API refuses stays in its dialog with why', (tester) async {
    final opened = await openTables(tester);
    opened.api.structureAnswer = (status: 409, code: 'tableHasEntries');

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.contract), ItemTablesScreen.editKey);
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ChangeDialog.messageKey), 'en categories.tableHasEntries');
  });

  testWidgets('AC-46.8: dragging a table sends the order of every table, the contract too, and it stays', (tester) async {
    final opened = await openTables(tester);

    await drag(tester, opened.api, ItemTablesScreen.handleKey(opened.ids[0]), 170);

    final every = [opened.first, ...opened.ids, opened.contract];
    final sent = [for (final id in opened.api.sentStructureChanges.single.$2['ids'] as List<dynamic>) id as String];
    final shown = [...every]..sort((first, second) => tester.getTopLeft(find.byKey(ItemTablesScreen.rowKey(first))).dy.compareTo(tester.getTopLeft(find.byKey(ItemTablesScreen.rowKey(second))).dy));
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.item}/tables/reorder');
    expect(sent.toSet(), every.toSet());
    expect(sent, shown);
    expect(sent, isNot(every));
  });

  testWidgets('a refused order of tables goes back to what the API holds, and says why', (tester) async {
    final opened = await openTables(tester);
    opened.api.structureAnswer = (status: 400, code: 'invalidOrder');

    await drag(tester, opened.api, ItemTablesScreen.handleKey(opened.ids[0]), 170);

    expect(text(tester, messageKeyOf('categories.invalidOrder').label), 'en categories.invalidOrder');
    expect(tester.getTopLeft(find.byKey(ItemTablesScreen.tableNameKey(opened.ids[0]))).dy, lessThan(tester.getTopLeft(find.byKey(ItemTablesScreen.tableNameKey(opened.ids[1]))).dy));
  });

  testWidgets('redix-api #102: a table is removed by a swipe with no question', (tester) async {
    final opened = await openTables(tester);
    expect(find.byKey(ItemTablesScreen.rowKey(opened.ids[0]).bar), findsOneWidget);

    await swipeToRemove(tester, opened.api, ItemTablesScreen.rowKey(opened.ids[0]));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(opened.api.sentStructureChanges.single.$1, 'DELETE /projects/project-0/items/${opened.item}/tables/${opened.ids[0]}');
    expect(find.byKey(ItemTablesScreen.tableNameKey(opened.ids[0])), findsNothing);
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[1])), 'دفان');
  });

  testWidgets('redix-api #193 G16: a table holding entries stays, and the refusal says why', (tester) async {
    final opened = await openTables(tester);
    opened.api.structureAnswer = (status: 409, code: 'tableHasEntries');

    await swipeToRemove(tester, opened.api, ItemTablesScreen.rowKey(opened.ids[0]));

    expect(text(tester, messageKeyOf('categories.tableHasEntries').label), 'en categories.tableHasEntries');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'مواد');
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/payment_choices.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/new_project_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/category.dart';
import 'package:redix/structure/item_tables_screen.dart';

import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';

import '../app_harness.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/one_field_dialog.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// The id the API gave the row named [name] among [rows].
  String idNamed(List<Map<String, Object>> rows, String name) => rows.singleWhere((row) => row['name'] == name)['id']! as String;

  /// Every item the API holds in the first project, of every category.
  List<Map<String, Object>> itemsHeld(FakeApi api) => [for (final category in api.categories['project-0']!) ...category['items']! as List<Map<String, Object>>];

  /// A project with العظم (الحفر, الحديد) and التشطيب, opened as far as its categories.
  Future<({FakeApi api, String bone, String finishing, String digging, String steel})> openCategories(WidgetTester tester, {String status = 'active', List<String> permissions = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final bone = api.addCategory('project-0', 'العظم');
    final finishing = api.addCategory('project-0', 'التشطيب');
    final digging = api.addItem(bone, 'الحفر');
    final steel = api.addItem(bone, 'الحديد', type: 'purchases');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    return (api: api, bone: bone['id'] as String, finishing: finishing['id'] as String, digging: digging['id'] as String, steel: steel['id'] as String);
  }

  Future<void> open(WidgetTester tester, FakeApi api, String categoryId) => act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.categoryTileKey(categoryId))));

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

  testWidgets('categories show in order with how many items each holds', (tester) async {
    final opened = await openCategories(tester);

    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'العظم');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
  });

  testWidgets('a category opens to its items, each with its type', (tester) async {
    final opened = await openCategories(tester);

    await open(tester, opened.api, opened.bone);

    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'الحفر');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.digging)), 'en categories.typeBoth');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.typePurchases');
  });

  testWidgets('a category with no items says so', (tester) async {
    final opened = await openCategories(tester);

    await open(tester, opened.api, opened.finishing);

    expect(text(tester, CategoriesScreen.noItemsKey(opened.finishing)), 'en categories.noItems');
  });

  testWidgets('a new category joins the list', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addCategoryKey)));
    await save(tester, opened.api, 'الملاحق');

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/categories');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الملاحق'});
    expect(text(tester, CategoriesScreen.categoryNameKey(idNamed(opened.api.categories['project-0']!, 'الملاحق'))), 'الملاحق');
    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
  });

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addCategoryKey)));
    await save(tester, opened.api, ' ');

    expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('a new item is sent with the type chosen, both unless changed', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await save(tester, opened.api, 'بند الدرج');
    expect(opened.api.sentStructureChanges.last.$2, {'name': 'بند الدرج', 'type': 'both'});

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.contractorPayments))));
    await save(tester, opened.api, 'دفعات العظم');

    expect(opened.api.sentStructureChanges.last.$1, '/projects/project-0/categories/${opened.bone}/items');
    expect(opened.api.sentStructureChanges.last.$2, {'name': 'دفعات العظم', 'type': 'contractorPayments'});
    expect(text(tester, CategoriesScreen.itemNameKey(idNamed(itemsHeld(opened.api), 'دفعات العظم'))), 'دفعات العظم');
  });

  testWidgets('a category and an item are renamed, starting from their names', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.renameCategoryKey(opened.bone))));
    expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'العظم');
    await save(tester, opened.api, 'الهيكل');
    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'الهيكل');

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.digging))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.renameItemKey)));
    await save(tester, opened.api, 'بند الحفر');
    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'بند الحفر');
    expect(opened.api.sentStructureChanges.last.$1, 'PUT /projects/project-0/items/${opened.digging}');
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
    expect(opened.api.sentStructureChanges.single.$2, {'ids': [opened.finishing, opened.bone]});
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy));
  });

  testWidgets('dragging an item sends the new order of its category', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await drag(tester, opened.api, CategoriesScreen.itemHandleKey(opened.digging), 160);

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/categories/${opened.bone}/items/reorder');
    expect(opened.api.sentStructureChanges.single.$2, {'ids': [opened.steel, opened.digging]});
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.itemKey(opened.steel))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.itemKey(opened.digging))).dy));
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

  testWidgets('AC-05.3: an item is disabled and enabled, never deleted', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    expect(find.byKey(CategoriesScreen.enableItemKey), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.disableItemKey)));
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.steel}/disable');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.disabled');

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    expect(find.byKey(CategoriesScreen.disableItemKey), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.enableItemKey)));
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.typePurchases');
  });

  testWidgets('a category is disabled and enabled, and says so', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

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
    await open(tester, opened.api, opened.bone);
    opened.api.structureAnswer = (status: 409, code: 'projectFinished');

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryMenuKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.disableCategoryKey(opened.bone))));

    expect(text(tester, messageKeyOf('categories.projectFinished').label), 'en categories.projectFinished');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
  });

  /// A project whose item الحفر holds مواد and دفان and a contract with مقاول الحفر, opened as far as its tables.
  Future<({FakeApi api, String item, String general, List<String> ids})> openTables(WidgetTester tester, {String status = 'active'}) async {
    final api = FakeApi()..addProject('مشروع A', status: status);
    final bone = api.addCategory('project-0', 'العظم');
    final item = api.addItem(bone, 'الحفر', subgroups: ['مواد', 'دفان']);
    api.contractTables[item['id'] as String] = [
      {'id': 'contract-1', 'kind': 'contract', 'name': 'مقاول الحفر', 'count': 27},
    ];
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    await open(tester, api, bone['id'] as String);
    if (status == 'active') {
      await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(item['id'] as String))));
      await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.tablesKey)));
    }
    final subgroups = item['subgroups']! as List<Map<String, Object>>;
    return (api: api, item: item['id'] as String, general: subgroups[0]['id'] as String, ids: [for (final subgroup in subgroups.skip(1)) subgroup['id'] as String]);
  }

  testWidgets('AC-46.8: an item lists every table its sheet prints, its general one and its contract too, and only a named subgroup is renamed or removed', (tester) async {
    final opened = await openTables(tester);

    expect(text(tester, ItemTablesScreen.tableNameKey(opened.general)), 'الحفر');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.general)), 'en categories.tablePurchases · 0');
    expect(text(tester, ItemTablesScreen.detailsKey('contract-1')), 'en categories.tableContract · 27');
    expect(find.byKey(ItemTablesScreen.menuKey(opened.general)), findsNothing);
    expect(find.byKey(ItemTablesScreen.rowKey('contract-1').swipe), findsNothing);
    expect(find.byKey(ItemTablesScreen.rowKey(opened.general).swipe), findsNothing);
    expect(find.byKey(ItemTablesScreen.rowKey(opened.ids[0]).swipe), findsOneWidget);
    expect(find.byKey(ItemTablesScreen.menuKey(opened.ids[0])), findsOneWidget);
  });

  testWidgets('a sub-table added here is offered in إضافة قيد as its table and sheet, and takes a purchase', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final bone = api.addCategory('project-0', 'تكلفة العظم');
    final item = api.addItem(bone, 'دفعات العظم');
    final method = api.addPaymentMethod('project-0', 'تحويل');
    api.addAccount('project-0', 'حساب المؤسسة', isMine: true);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    await open(tester, api, bone['id'] as String);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(item['id'] as String))));
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.tablesKey)));

    await act(tester, api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await save(tester, api, 'الجلاي');
    final added = (item['subgroups']! as List<Map<String, Object>>).last['id']! as String;
    for (var back = 0; back < 2; back++) {
      await act(tester, api, () => tester.pageBack());
    }
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));
    await act(tester, api, () => tester.tap(find.byKey(TablePicker.optionKey(added))));

    expect(tester.widget<TablePicker>(find.byKey(AddEntryScreen.tableKey)).chosen.label, 'الجلاي (دفعات العظم)');
    await tester.ensureVisible(find.byKey(AddEntryScreen.amountKey));
    await tester.enterText(find.byKey(AddEntryScreen.amountKey), '500');
    await tester.ensureVisible(find.byKey(PaymentChoices.paymentMethodKey(method['id']! as String)));
    await act(tester, api, () => tester.tap(find.byKey(PaymentChoices.paymentMethodKey(method['id']! as String))));
    await tester.ensureVisible(find.byKey(AddEntryScreen.draftKey));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.draftKey)));

    final sent = api.sentEntries.single;
    expect((sent['itemId'], sent['tableId'], sent['amount']), (item['id'], added, 500));
  });

  testWidgets('an item that takes no purchases offers no sub-table to add, since a sub-table holds purchases', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final bone = api.addCategory('project-0', 'تكلفة العظم');
    final item = api.addItem(bone, 'دفعات العظم', type: 'contractorPayments');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    await open(tester, api, bone['id'] as String);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(item['id'] as String))));
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.tablesKey)));

    expect(isEnabled(tester, ItemTablesScreen.addKey), isFalse);
  });

  testWidgets('a subgroup is added to the tables and renamed there', (tester) async {
    final opened = await openTables(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await save(tester, opened.api, 'أسمنت');
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.item}/subgroups');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'أسمنت'});
    final subgroups = itemsHeld(opened.api).singleWhere((item) => item['id'] == opened.item)['subgroups']! as List<Map<String, Object>>;
    expect(text(tester, ItemTablesScreen.tableNameKey(idNamed(subgroups, 'أسمنت'))), 'أسمنت');

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.renameKey);
    await save(tester, opened.api, 'مواد بناء');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'مواد بناء');
  });

  testWidgets('AC-46.8: dragging a table sends the order of every table, the general one and the contract too, and it stays', (tester) async {
    final opened = await openTables(tester);

    await drag(tester, opened.api, ItemTablesScreen.handleKey(opened.ids[0]), 170);

    final every = [opened.general, ...opened.ids, 'contract-1'];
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

  testWidgets('redix-api #102: a named subgroup is removed by a swipe with no question', (tester) async {
    final opened = await openTables(tester);
    expect(find.byKey(ItemTablesScreen.rowKey(opened.ids[0]).bar), findsOneWidget);

    await swipeToRemove(tester, opened.api, ItemTablesScreen.rowKey(opened.ids[0]));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);

    expect(opened.api.sentStructureChanges.single.$1, 'DELETE /projects/project-0/items/${opened.item}/subgroups/${opened.ids[0]}');
    expect(find.byKey(ItemTablesScreen.tableNameKey(opened.ids[0])), findsNothing);
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[1])), 'دفان');
  });

  testWidgets('a subgroup that entries use stays, and the refusal says why', (tester) async {
    final opened = await openTables(tester);
    opened.api.structureAnswer = (status: 409, code: 'subgroupInUse');

    await swipeToRemove(tester, opened.api, ItemTablesScreen.rowKey(opened.ids[0]));

    expect(text(tester, messageKeyOf('categories.subgroupInUse').label), 'en categories.subgroupInUse');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'مواد');
  });

  testWidgets('an item\'s type changes from its menu, starting from the one it has', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.changeTypeKey)));
    expect(RadioGroup.maybeOf<ItemType>(tester.element(find.byKey(CategoriesScreen.itemTypeKey(ItemType.purchases))))!.groupValue, ItemType.purchases);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/type');
    expect(opened.api.sentStructureChanges.single.$2, {'type': 'both'});
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.typeBoth');
  });

  testWidgets('AC-46.9: an item chooses from its menu whether its sheet calculates a percentage for each table, and the menu shows the choice', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    expect(tester.widget<CheckedPopupMenuItem<VoidCallback>>(find.byKey(CategoriesScreen.tablePercentagesKey)).checked, isFalse);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.tablePercentagesKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/table-percentages');
    expect(opened.api.sentStructureChanges.single.$2, {'isOn': true});
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    expect(tester.widget<CheckedPopupMenuItem<VoidCallback>>(find.byKey(CategoriesScreen.tablePercentagesKey)).checked, isTrue);
  });

  testWidgets('FR-38: an item\'s side comes first, and revenue offers only revenue types', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.changeTypeKey)));
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.sale)), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both)), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.vatRefund))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$2, {'type': 'vatRefund'});
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en categories.typeVatRefund');
  });

  testWidgets('an item with entries keeps its type, and the dialog says why', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);
    opened.api.structureAnswer = (status: 409, code: 'itemHasEntries');

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.changeTypeKey)));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ChangeDialog.messageKey), 'en categories.itemHasEntries');
  });

  testWidgets('a list that cannot be read offers to try again', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    api.online = false;
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, ApiListBody.messageKey), 'en categories.loadFailed');
  });

  testWidgets('a project with no categories says so', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, ApiListBody.emptyKey), 'en categories.empty');
  });

  testWidgets('a finished project shows its structure with nothing to change', (tester) async {
    final opened = await openCategories(tester, status: 'finished');
    await open(tester, opened.api, opened.bone);

    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'الحفر');
    expect(isEnabled(tester, CategoriesScreen.addCategoryKey), isFalse);
    expect(find.byKey(CategoriesScreen.hintKey), findsNothing);
    expect(find.byKey(CategoriesScreen.categoryHandleKey(opened.bone)), findsNothing);
    expect(find.byKey(CategoriesScreen.addItemKey(opened.bone)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemHandleKey(opened.digging)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemMenuKey(opened.digging)), findsNothing);
  });

  testWidgets('without the permission there is no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
    await openProject(tester, api);

    await showProjectSetting(tester, HomeScreen.categoriesKey('project-0'));
    expect(find.byKey(HomeScreen.categoriesKey('project-0')), findsNothing);
  });

  group('a new project', () {
    Future<void> openNewProject(WidgetTester tester, FakeApi api) async {
      await pumpRedix(tester, api, stored: {'session': keptSession});
      await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.newProjectKey)));
    }

    Future<void> submit(WidgetTester tester, FakeApi api) => act(tester, api, () async {
      await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
      await tester.ensureVisible(find.byKey(NewProjectScreen.submitKey));
      await tester.tap(find.byKey(NewProjectScreen.submitKey));
    });

    testWidgets('copies from the default template unless told otherwise', (tester) async {
      final api = FakeApi()..addProject('مشروع A');
      await openNewProject(tester, api);

      await submit(tester, api);

      expect(api.sentProjectChanges.single.$2.containsKey('structureSourceId'), isFalse);
    });

    testWidgets('AC-05.2: can copy from an approved earlier project, and offers no other', (tester) async {
      final api = FakeApi()
        ..addProject('مشروع A')
        ..addProject('مشروع E', status: 'finished')
        ..addProject('مشروع D', status: 'pendingApproval');
      await openNewProject(tester, api);

      await tester.ensureVisible(find.byKey(NewProjectScreen.structureSourceKey));
      await act(tester, api, () => tester.tap(find.byKey(NewProjectScreen.structureSourceKey)));
      expect(tester.widgetList<Text>(find.byKey(NewProjectScreen.structureSourceOptionKey('').label)).map((label) => label.data).toSet(), {'en projects.defaultTemplate'});
      expect(find.byKey(NewProjectScreen.structureSourceOptionKey('project-2')), findsNothing);
      await act(tester, api, () => tester.tap(find.byKey(NewProjectScreen.structureSourceOptionKey('project-1').label).hitTestable()));
      await submit(tester, api);

      expect(api.sentProjectChanges.single.$2['structureSourceId'], 'project-1');
    });

    testWidgets('redix-api #126 D2: offers no project the user was made inactive in, and still offers one he is active in', (tester) async {
      final api = FakeApi()..addProject('مشروع A');
      api.makeInactive(api.addProject('مشروع B'));
      await openNewProject(tester, api);

      await tester.ensureVisible(find.byKey(NewProjectScreen.structureSourceKey));
      await act(tester, api, () => tester.tap(find.byKey(NewProjectScreen.structureSourceKey)));

      expect(find.byKey(NewProjectScreen.structureSourceOptionKey('project-0')), findsWidgets);
      expect(find.byKey(NewProjectScreen.structureSourceOptionKey('project-1')), findsNothing);
    });

    testWidgets('says when the earlier project cannot be copied', (tester) async {
      final api = FakeApi()
        ..addProject('مشروع A')
        ..projectAnswer = (status: 400, code: 'unknownSource');
      await openNewProject(tester, api);

      await submit(tester, api);

      expect(text(tester, NewProjectScreen.messageKey), 'en projects.unknownSource');
    });

    testWidgets('the sign-in page offers no earlier project', (tester) async {
      await pumpRedix(tester, FakeApi());
      final api = FakeApi();
      await act(tester, api, () async {
        await tester.ensureVisible(find.byKey(SignInScreen.registerKey));
        await tester.tap(find.byKey(SignInScreen.registerKey));
      });

      expect(find.byKey(NewProjectScreen.structureSourceKey), findsNothing);
    });
  });
}

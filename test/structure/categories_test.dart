// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/category.dart';
import 'package:redix/structure/columns.dart';
import 'package:redix/structure/item_tables_screen.dart';
import 'package:redix/structure/set_columns_screen.dart';

import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';

import '../app_harness.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/ui/search_line.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// The id the API gave the row named [name] among [rows].
  String idNamed(List<Map<String, Object>> rows, String name) => rows.singleWhere((row) => row['name'] == name)['id']! as String;

  /// Every item the API holds in the first project, of every category.
  List<Map<String, Object>> itemsHeld(FakeApi api) => [for (final category in api.categories['project-0']!) ...category['items']! as List<Map<String, Object>>];

  /// A project with العظم (الحفر, الحديد) and التشطيب of its expenses, المبيعات of its revenue, and three column sets, opened as far as its categories.
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel, String other, String tables, String contracts})> openCategories(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
  }) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final other = api.addColumnSet('project-0', 'أعمدة أخرى')['id']! as String;
    final tables = api.addColumnSet('project-0', 'أعمدة المشتريات', forTables: ['both', 'purchases'])['id']! as String;
    final contracts = api.addColumnSet('project-0', 'أعمدة العقود', forContracts: ['both', 'contractorPayments'])['id']! as String;
    final bone = api.addCategory('project-0', 'العظم');
    final finishing = api.addCategory('project-0', 'التشطيب');
    final sales = api.addCategory('project-0', 'المبيعات', isRevenue: true);
    final digging = api.addItem(bone, 'الحفر', setId: tables, contractsSetId: contracts);
    final steel = api.addItem(bone, 'الحديد', type: 'purchases', setId: tables);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    return (
      api: api,
      bone: bone['id'] as String,
      finishing: finishing['id'] as String,
      sales: sales['id'] as String,
      digging: digging['id'] as String,
      steel: steel['id'] as String,
      other: other,
      tables: tables,
      contracts: contracts,
    );
  }

  /// Opens the menu of the item [itemId] and chooses the entry keyed [entry] in it.
  Future<void> choose(WidgetTester tester, FakeApi api, String itemId, Key entry) async {
    await tester.ensureVisible(find.byKey(CategoriesScreen.itemMenuKey(itemId)));
    await tester.pumpAndSettle();
    await chooseFromMenu(tester, api, CategoriesScreen.itemMenuKey(itemId), entry);
  }

  /// Chooses [option] in the drop-down keyed [field].
  Future<void> pick(WidgetTester tester, FakeApi api, Key field, Key option) async {
    await act(tester, api, () => tester.tap(find.byKey(field)));
    await act(tester, api, () => tester.tap(find.byKey(option.label).hitTestable()));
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

  testWidgets('a new item is sent with its category, the type chosen, both unless changed, and the sets its type starts from', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await save(tester, opened.api, 'بند الدرج');
    expect(opened.api.sentStructureChanges.last.$1, '/projects/project-0/items');
    expect(opened.api.sentStructureChanges.last.$2, {'name': 'بند الدرج', 'type': 'both', 'categoryId': opened.bone, 'setId': opened.tables, 'contractsSetId': opened.contracts});

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.contractorPayments))));
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: false)), findsNothing, reason: 'it has no table but its contracts');
    await save(tester, opened.api, 'دفعات العظم');

    final sent = opened.api.sentStructureChanges.last.$2;
    expect((sent['name'], sent['type'], sent['categoryId'], sent['contractsSetId']), ('دفعات العظم', 'contractorPayments', opened.bone, opened.contracts));
    expect(text(tester, CategoriesScreen.itemNameKey(idNamed(itemsHeld(opened.api), 'دفعات العظم'))), 'دفعات العظم');
  });

  testWidgets('redix-api #193 G11, R11: a new item points at another set chosen for its tables and for its contracts', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await pick(tester, opened.api, CategoriesScreen.setKey(ofContracts: false), CategoriesScreen.setOptionKey(opened.other, ofContracts: false));
    await pick(tester, opened.api, CategoriesScreen.setKey(ofContracts: true), CategoriesScreen.setOptionKey(opened.tables, ofContracts: true));
    await save(tester, opened.api, 'بند الدرج');

    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['setId'], sent['contractsSetId']), (opened.other, opened.tables));
  });

  testWidgets('redix-api #193 R19: an item added in a category is of its side, so its dialog asks no side', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    expect(find.byKey(CategoriesScreen.sideChoiceKey), findsNothing);
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.sale)), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey)));

    await tester.ensureVisible(find.byKey(CategoriesScreen.categoryTileKey(opened.sales)));
    await tester.pumpAndSettle();
    await open(tester, opened.api, opened.sales);
    await tester.ensureVisible(find.byKey(CategoriesScreen.addItemKey(opened.sales)));
    await tester.pumpAndSettle();
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.sales))));
    expect(find.byKey(CategoriesScreen.sideChoiceKey), findsNothing);
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both)), findsNothing);
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: true)), findsNothing, reason: 'a revenue item has no contracts');
    await save(tester, opened.api, 'بيع الوحدات');

    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['type'], sent['categoryId'], sent['setId']), ('otherRevenue', opened.sales, opened.other));
  });

  testWidgets('redix-api #193 R18, R19: an item is added standing alone, on the side chosen, and joins that side by itself', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addStandingItemKey)));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.otherRevenue))));
    await save(tester, opened.api, 'الإيجار');

    final sent = opened.api.sentStructureChanges.single;
    expect((sent.$1, sent.$2['name'], sent.$2['type'], sent.$2.containsKey('categoryId')), ('/projects/project-0/items', 'الإيجار', 'otherRevenue', false));
    final added = idNamed(itemsHeld(opened.api), 'الإيجار');
    await tester.ensureVisible(find.byKey(CategoriesScreen.itemNameKey(added)));
    expect(text(tester, CategoriesScreen.itemDetailsKey(added)), 'en categories.typeOtherRevenue');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.itemKey(added))).dy, greaterThan(tester.getTopLeft(find.byKey(CategoriesScreen.sideTitleKey(isRevenue: true))).dy));
  });

  testWidgets('redix-api #193 R19: an item moves into another category of its side, or stands alone', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await choose(tester, opened.api, opened.steel, CategoriesScreen.moveItemKey);
    expect(tester.widget<DropdownButtonFormField<String>>(find.byKey(CategoriesScreen.categoryChoiceKey)).initialValue, opened.bone);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryChoiceKey)));
    expect(find.byKey(CategoriesScreen.categoryOptionKey(opened.sales)), findsNothing, reason: 'the revenue is the other side');
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.categoryOptionKey(opened.finishing).label).hitTestable()));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/category');
    expect(opened.api.sentStructureChanges.single.$2, {'categoryId': opened.finishing});
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.finishing)), 'en categories.items: 1');

    await choose(tester, opened.api, opened.digging, CategoriesScreen.moveItemKey);
    await pick(tester, opened.api, CategoriesScreen.categoryChoiceKey, CategoriesScreen.categoryOptionKey(''));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.last.$2, isEmpty);
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 0');
    expect(find.byKey(CategoriesScreen.cardKey(opened.digging)), findsOneWidget);
  });

  testWidgets('redix-api #193 R11: an item points at other sets, from the ones it has', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await choose(tester, opened.api, opened.digging, CategoriesScreen.itemSetsKey);
    expect(tester.widget<DropdownButtonFormField<String>>(find.byKey(CategoriesScreen.setKey(ofContracts: false))).initialValue, opened.tables);
    expect(tester.widget<DropdownButtonFormField<String>>(find.byKey(CategoriesScreen.setKey(ofContracts: true))).initialValue, opened.contracts);
    await pick(tester, opened.api, CategoriesScreen.setKey(ofContracts: false), CategoriesScreen.setOptionKey(opened.other, ofContracts: false));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.digging}/column-sets');
    expect(opened.api.sentStructureChanges.single.$2, {'setId': opened.other, 'contractsSetId': opened.contracts});
  });

  testWidgets('redix-api #193 R11: an item with no contracts points at one set, its tables\'', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await choose(tester, opened.api, opened.steel, CategoriesScreen.itemSetsKey);

    expect(find.byKey(CategoriesScreen.setKey(ofContracts: false)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: true)), findsNothing);
  });

  testWidgets('redix-api #193 R11: an item\'s menu names the set of its tables and of its contracts, and opens its columns', (tester) async {
    final opened = await openCategories(tester);
    opened.api.addColumn(Columns.pathOf('project-0', opened.contracts), 'رقم الشيك');
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.digging))));
    expect(text(tester, CategoriesScreen.columnsKey(ofContracts: false).label), 'en columnSets.ofTables: أعمدة المشتريات');
    expect(text(tester, CategoriesScreen.columnsKey(ofContracts: true).label), 'en columnSets.ofContracts: أعمدة العقود');
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.columnsKey(ofContracts: true))));

    expect(text(tester, ScreenTitle.subjectKey), 'أعمدة العقود');
    expect(text(tester, SetColumnsScreen.nameKey(opened.api.columns[Columns.pathOf('project-0', opened.contracts)]!.last['id']! as String)), 'رقم الشيك');
  });

  testWidgets('AC-41.3: an item takes columns of its own, a copy of its set under its name, which its menu then names', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await choose(tester, opened.api, opened.digging, CategoriesScreen.ownColumnsKey(ofContracts: true));

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.digging}/own-columns');
    expect(opened.api.sentStructureChanges.single.$2, {'ofContracts': true});
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.digging))));
    expect(text(tester, CategoriesScreen.columnsKey(ofContracts: true).label), 'en columnSets.ofContracts: الحفر');
    expect(text(tester, CategoriesScreen.columnsKey(ofContracts: false).label), 'en columnSets.ofTables: أعمدة المشتريات');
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
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية', type: 'purchases')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    expect(text(tester, CategoriesScreen.itemNameKey(alone)), 'مصروفات نثرية');
    expect(find.byKey(CategoriesScreen.itemMenuKey(alone)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.categoryTileKey(alone)), findsNothing);
    expect(find.byKey(CategoriesScreen.cardKey(alone).bar), findsNothing);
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
    expect(opened.api.sentStructureChanges.single.$2, {'ids': [opened.finishing, opened.bone]}, reason: 'the order of its side alone (redix-api #193, R19)');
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
    await tester.ensureVisible(find.byKey(PaymentMethodField.paymentMethodKey(method['id']! as String)));
    await act(tester, api, () => tester.tap(find.byKey(PaymentMethodField.paymentMethodKey(method['id']! as String))));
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
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: true)), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both))));
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: false)), findsNothing, reason: 'it keeps the set of its tables');
    expect(find.byKey(CategoriesScreen.setKey(ofContracts: true)), findsOneWidget, reason: 'it has contracts from now on');
    await tester.ensureVisible(find.byKey(ChangeDialog.saveKey));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.steel}/type');
    expect(opened.api.sentStructureChanges.single.$2, {'type': 'both', 'setId': opened.tables, 'contractsSetId': opened.contracts});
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
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final alone = api.addStandingItem('project-0', 'مصروفات نثرية', type: 'purchases')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));

    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(alone))));
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.changeTypeKey)));
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.sale)), findsNothing);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both)), findsNothing);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemTypeKey(ItemType.vatRefund))));
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(api.sentStructureChanges.single.$2['type'], 'vatRefund');
    expect(text(tester, CategoriesScreen.itemDetailsKey(alone)), 'en categories.typeVatRefund');
  });

  testWidgets('redix-api #193 R19: an item in a category changes to a type of its side alone, so its dialog asks no side', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.steel))));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.changeTypeKey)));

    expect(find.byKey(CategoriesScreen.sideKey(isRevenue: true)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.both)), findsOneWidget);
    expect(find.byKey(CategoriesScreen.itemTypeKey(ItemType.sale)), findsNothing);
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
    await open(tester, opened.api, opened.bone);

    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'الحفر');
    expect(isEnabled(tester, CategoriesScreen.addCategoryKey), isFalse);
    expect(isEnabled(tester, CategoriesScreen.addStandingItemKey), isFalse);
    expect(find.byKey(CategoriesScreen.hintKey), findsNothing);
    expect(find.byKey(CategoriesScreen.categoryHandleKey(opened.bone)), findsNothing);
    expect(find.byKey(CategoriesScreen.addItemKey(opened.bone)), findsNothing);
    expect(find.byKey(CategoriesScreen.itemHandleKey(opened.digging)), findsNothing);
    expect(find.byKey(CategoriesScreen.cardKey(opened.bone).bar), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(opened.digging))));
    expect(find.byKey(CategoriesScreen.columnsKey(ofContracts: false)), findsOneWidget, reason: 'whoever opens it reads its columns');
    for (final change in [CategoriesScreen.ownColumnsKey(ofContracts: false), CategoriesScreen.renameItemKey, CategoriesScreen.tablesKey, CategoriesScreen.moveItemKey, CategoriesScreen.itemSetsKey]) {
      expect(find.byKey(change), findsNothing);
    }
  });

  testWidgets('without the permission there is no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
    await openProject(tester, api);

    await showProjectSetting(tester, HomeScreen.categoriesKey('project-0'));
    expect(find.byKey(HomeScreen.categoriesKey('project-0')), findsNothing);
  });
}

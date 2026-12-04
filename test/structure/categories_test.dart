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
import 'package:redix/structure/set_choice.dart';
import 'package:redix/structure/table_fields.dart';
import 'package:redix/suppliers/supplier_picker.dart';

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

  /// A project with العظم (الحفر, الحديد) and التشطيب of its expenses, المبيعات of its revenue, and four column sets, opened as far as its categories.
  Future<({FakeApi api, String bone, String finishing, String sales, String digging, String steel, String other, String tables, String revenue, String contracts})> openCategories(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
    bool hasSets = true,
  }) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final other = api.addColumnSet('project-0', 'أعمدة أخرى')['id']! as String;
    final tables = api.addColumnSet('project-0', 'أعمدة المشتريات', forTables: ['expenses'])['id']! as String;
    final revenue = api.addColumnSet('project-0', 'أعمدة الإيرادات', forTables: ['revenue'])['id']! as String;
    final contracts = api.addColumnSet('project-0', 'أعمدة العقود', forContracts: true)['id']! as String;
    final bone = api.addCategory('project-0', 'العظم');
    final finishing = api.addCategory('project-0', 'التشطيب');
    final sales = api.addCategory('project-0', 'المبيعات', isRevenue: true);
    final digging = api.addItem(bone, 'الحفر', tables: ['دفان'], setId: tables);
    final steel = api.addItem(bone, 'الحديد', setId: tables);
    if (!hasSets) {
      api.columnSets['project-0']!.clear();
    }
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
      revenue: revenue,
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
    await tester.ensureVisible(find.byKey(field));
    await tester.pumpAndSettle();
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

  Future<void> tapVisible(WidgetTester tester, FakeApi api, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(find.byKey(key)));
  }

  Future<void> addTable(WidgetTester tester, FakeApi api) => tapVisible(tester, api, CategoriesScreen.addTableKey);

  /// Saves the table asked for, named [name].
  Future<void> saveTable(WidgetTester tester, FakeApi api, String name) => act(tester, api, () async {
    await tester.enterText(find.byKey(TableFields.nameKey(0)), name);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  testWidgets('categories show in order with how many items each holds', (tester) async {
    final opened = await openCategories(tester);

    expect(text(tester, CategoriesScreen.categoryNameKey(opened.bone)), 'العظم');
    expect(text(tester, CategoriesScreen.categoryDetailsKey(opened.bone)), 'en categories.items: 2');
    expect(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.bone))).dy, lessThan(tester.getTopLeft(find.byKey(CategoriesScreen.cardKey(opened.finishing))).dy));
  });

  testWidgets('redix-api #193 R22: a category opens to its items, each with how many tables it has', (tester) async {
    final opened = await openCategories(tester);

    await open(tester, opened.api, opened.bone);

    expect(text(tester, CategoriesScreen.itemNameKey(opened.digging)), 'الحفر');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.digging)), 'en reports.tablesCount 2');
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en reports.tablesCount 1');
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

  testWidgets('redix-api #193 R21: a new item is sent with its category, its side and one table, on the columns the newest table of its kind uses (D25)', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    expect(text(tester, CategoriesScreen.newTableKey(0).title), 'en tables.numbered 1');
    await save(tester, opened.api, 'بند الدرج');

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items');
    expect(opened.api.sentStructureChanges.single.$2, {
      'name': 'بند الدرج',
      'type': 'expenses',
      'categoryId': opened.bone,
      'tables': [
        {'setId': opened.tables, 'name': ''},
      ],
    });
    expect(text(tester, CategoriesScreen.itemNameKey(idNamed(itemsHeld(opened.api), 'بند الدرج'))), 'بند الدرج');
  });

  testWidgets('redix-api #193 R22, R23: a new item takes any number of tables, each with its name and its own columns', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'بند الدرج');
    await tester.enterText(find.byKey(TableFields.nameKey(0)), 'مواد');
    await addTable(tester, opened.api);
    await tester.enterText(find.byKey(TableFields.nameKey(1)), 'أجور');
    await pick(tester, opened.api, TableFields.setKey(1), TableFields.setOptionKey(1, opened.other));
    await addTable(tester, opened.api);
    await tapVisible(tester, opened.api, CategoriesScreen.removeTableKey(2));
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$2['tables'], [
      {'setId': opened.tables, 'name': 'مواد'},
      {'setId': opened.other, 'name': 'أجور'},
    ]);
    expect(text(tester, CategoriesScreen.itemDetailsKey(idNamed(itemsHeld(opened.api), 'بند الدرج'))), 'en reports.tablesCount 2');
  });

  group('a new column set where a table asks its columns (redix-api #193, R46)', () {
    final choice = TableFields.setKey(0);

    /// Add item open with [name] typed.
    Future<void> addItemNamed(WidgetTester tester, FakeApi api, String category, String name) async {
      await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(category))));
      await tester.enterText(find.byKey(OneFieldDialog.fieldKey), name);
      await tester.pumpAndSettle();
    }

    /// What the new set's name starts with.
    String offered(WidgetTester tester) => tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey).last).controller!.text;

    Future<void> saveSet(WidgetTester tester, FakeApi api, String name) async {
      await tester.enterText(find.byKey(OneFieldDialog.fieldKey).last, name);
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey).last));
    }

    testWidgets('R46, R57: it is added there, its columns open, and on coming back it is the one chosen, with what was typed kept', (tester) async {
      final opened = await openCategories(tester);
      await open(tester, opened.api, opened.bone);
      await addItemNamed(tester, opened.api, opened.bone, 'بند الدرج');
      expect(text(tester, SetChoice.addKeyOf(choice).label), 'en columns.newSet');

      await tapVisible(tester, opened.api, SetChoice.addKeyOf(choice));
      await saveSet(tester, opened.api, 'أعمدة الدرج');
      final set = idNamed(opened.api.columnSets['project-0']!, 'أعمدة الدرج');
      expect((text(tester, ScreenTitle.titleKey), text(tester, ScreenTitle.subjectKey)), ('en columns.title', 'أعمدة الدرج'));

      await pressBack(tester, opened.api);
      expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'بند الدرج');
      await tapVisible(tester, opened.api, ChangeDialog.saveKey);

      expect(opened.api.sentStructureChanges.last.$2['tables'], [
        {'setId': set, 'name': ''},
      ]);
    });

    testWidgets("R58: its name starts as the table's, else its item's", (tester) async {
      final opened = await openCategories(tester);
      await open(tester, opened.api, opened.bone);
      await addItemNamed(tester, opened.api, opened.bone, 'بند الدرج');

      await tapVisible(tester, opened.api, SetChoice.addKeyOf(choice));
      expect(offered(tester), 'بند الدرج');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey).last));

      await tester.enterText(find.byKey(TableFields.nameKey(0)), 'مواد');
      await tapVisible(tester, opened.api, SetChoice.addKeyOf(choice));
      expect(offered(tester), 'مواد');
    });

    testWidgets('R46: in a project with no set the button says to add the columns here, in place of the choice', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
      final bone = api.addCategory('project-0', 'العظم')['id']! as String;
      await openProject(tester, api);
      await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
      await open(tester, api, bone);
      await addItemNamed(tester, api, bone, 'بند الدرج');

      expect(text(tester, SetChoice.addKeyOf(choice).label), 'en columns.addHere');
      expect(find.byKey(choice.field), findsNothing);
    });

    testWidgets('a refused one stays in its dialog with why, and the choice stays as it was', (tester) async {
      final opened = await openCategories(tester);
      await open(tester, opened.api, opened.bone);
      await addItemNamed(tester, opened.api, opened.bone, 'بند الدرج');
      await tapVisible(tester, opened.api, SetChoice.addKeyOf(choice));

      await saveSet(tester, opened.api, ' ');
      expect(text(tester, ChangeDialog.messageKey), 'en columnSets.invalidName');
      opened.api.structureAnswer = (status: 409, code: 'setNameTaken');
      await saveSet(tester, opened.api, 'أعمدة المشتريات');
      expect(text(tester, ChangeDialog.messageKey), 'en columnSets.setNameTaken');

      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey).last));
      expect(tester.widget<DropdownButtonFormField<String>>(find.byKey(choice.field)).initialValue, opened.tables);
    });
  });

  testWidgets('redix-api #193 R24: a table ticked «عقد» asks its contractor and value in place of its name, on the columns of the newest contract, and is sent so', (tester) async {
    final opened = await openCategories(tester);
    final contractor = opened.api.addSupplier('project-0', 'مقاول الدرج')['id']! as String;
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'بند الدرج');
    await tapVisible(tester, opened.api, TableFields.contractKey(0));
    expect(find.byKey(TableFields.nameKey(0)), findsNothing, reason: 'a contract is named after its contractor');
    await tapVisible(tester, opened.api, TableFields.contractorKey(0));
    await act(tester, opened.api, () => tester.tap(find.byKey(SupplierPicker.rowKey(contractor))));
    expect(text(tester, TableFields.contractorKey(0).label), 'مقاول الدرج');
    await tester.enterText(find.byKey(TableFields.valueKey(0)), '34,000');
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$2['tables'], [
      {'setId': opened.contracts, 'isContract': true, 'supplierId': contractor, 'isOpenValue': false, 'value': 34000.0},
    ]);
  });

  testWidgets('redix-api #193 R24: a contract of open value asks no value; a value missing or zero is refused in the dialog, and nothing is sent', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'بند الدرج');
    await tapVisible(tester, opened.api, TableFields.contractKey(0));
    for (final value in ['', '0']) {
      await tester.enterText(find.byKey(TableFields.valueKey(0)), value);
      await tapVisible(tester, opened.api, ChangeDialog.saveKey);
      expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidValue', reason: '«$value»');
    }
    expect(opened.api.sentStructureChanges, isEmpty);

    await tapVisible(tester, opened.api, TableFields.openValueKey(0));
    expect(find.byKey(TableFields.valueKey(0)), findsNothing);
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);
    final sent = (opened.api.sentStructureChanges.single.$2['tables'] as List<dynamic>).single as Map<String, dynamic>;
    expect((sent['isOpenValue'], sent.containsKey('value')), (true, false));
  });

  testWidgets('redix-api #193 R44: a table, named or a contract, is refused in the dialog while the project has no column set, and an item without tables is added', (tester) async {
    final opened = await openCategories(tester, hasSets: false);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'بند الدرج');
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);
    expect(text(tester, ChangeDialog.messageKey), 'en categories.setNeeded');

    await tapVisible(tester, opened.api, TableFields.contractKey(0));
    await tapVisible(tester, opened.api, TableFields.openValueKey(0));
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);
    expect(text(tester, ChangeDialog.messageKey), 'en categories.setNeeded');
    expect(opened.api.sentStructureChanges, isEmpty);

    await tapVisible(tester, opened.api, CategoriesScreen.removeTableKey(0));
    await tapVisible(tester, opened.api, ChangeDialog.saveKey);
    expect(opened.api.sentStructureChanges.single.$2['name'], 'بند الدرج');
  });

  testWidgets('redix-api #193 D29: whoever does not keep the settings finds the «عقد» tick gray', (tester) async {
    final opened = await openCategories(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'manageSettings') permission]);
    await open(tester, opened.api, opened.bone);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));

    expect(tester.widget<CheckboxListTile>(find.byKey(TableFields.contractKey(0))).onChanged, isNull);
    expect(tester.widget<CheckboxListTile>(find.byKey(TableFields.contractKey(0))).value, isFalse);
  });

  testWidgets('redix-api #193 R19, G25: an item added in a category is of its side, so its dialog asks no side, and a revenue item\'s tables are no contracts', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.bone))));
    expect(find.byKey(CategoriesScreen.sideChoiceKey), findsNothing);
    expect(find.byKey(TableFields.contractKey(0)), findsOneWidget);
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey)));

    await tester.ensureVisible(find.byKey(CategoriesScreen.categoryTileKey(opened.sales)));
    await tester.pumpAndSettle();
    await open(tester, opened.api, opened.sales);
    await tester.ensureVisible(find.byKey(CategoriesScreen.addItemKey(opened.sales)));
    await tester.pumpAndSettle();
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addItemKey(opened.sales))));
    expect(find.byKey(CategoriesScreen.sideChoiceKey), findsNothing);
    expect(find.byKey(TableFields.contractKey(0)), findsNothing, reason: 'a revenue item has no contracts');
    await save(tester, opened.api, 'بيع الوحدات');

    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['type'], sent['categoryId']), ('revenue', opened.sales));
    expect(sent['tables'], [
      {'setId': opened.revenue, 'name': ''},
    ]);
  });

  testWidgets('redix-api #193 R18, R19: an item is added standing alone, on the side chosen, its tables on the columns of that side, and joins that side by itself', (tester) async {
    final opened = await openCategories(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.addStandingItemKey)));
    await tapVisible(tester, opened.api, TableFields.contractKey(0));
    await act(tester, opened.api, () => tester.tap(find.byKey(CategoriesScreen.sideKey(isRevenue: true))));
    await save(tester, opened.api, 'الإيجار');

    final sent = opened.api.sentStructureChanges.single;
    expect((sent.$1, sent.$2['name'], sent.$2['type'], sent.$2.containsKey('categoryId')), ('/projects/project-0/items', 'الإيجار', 'revenue', false));
    expect(sent.$2['tables'], [
      {'setId': opened.revenue, 'name': ''},
    ], reason: 'a table ticked a contract is one no more on the revenue side');
    final added = idNamed(itemsHeld(opened.api), 'الإيجار');
    await tester.ensureVisible(find.byKey(CategoriesScreen.itemNameKey(added)));
    expect(text(tester, CategoriesScreen.itemDetailsKey(added)), 'en reports.tablesCount 1');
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
    expect(text(tester, CategoriesScreen.itemDetailsKey(opened.steel)), 'en reports.tablesCount 1');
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

  /// A project whose item الحفر holds مواد and دفان and a contract with مقاول الحفر, opened as far as its tables, by whoever holds [permissions].
  Future<({FakeApi api, String item, String first, List<String> ids, String contract, String set, String contracts, String other})> openTables(WidgetTester tester, {List<String> permissions = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    final set = api.addColumnSet('project-0', 'أعمدة المشتريات', forTables: ['expenses'])['id']! as String;
    final contracts = api.addColumnSet('project-0', 'أعمدة العقود', forContracts: true)['id']! as String;
    final other = api.addColumnSet('project-0', 'أعمدة أخرى')['id']! as String;
    final bone = api.addCategory('project-0', 'العظم');
    final item = api.addItem(bone, 'الحفر', tables: ['مواد', 'دفان'], setId: set);
    final itemId = item['id']! as String;
    final contract = api.addContract('project-0', 'مقاول الحفر', itemName: 'الحفر', itemId: itemId, setId: contracts, value: 34000, paid: 10000)['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    await open(tester, api, bone['id']! as String);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(itemId))));
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.tablesKey)));
    final [first, ...ids] = FakeApi.tableIdsOf(item);
    return (api: api, item: itemId, first: first, ids: ids, contract: contract, set: set, contracts: contracts, other: other);
  }

  testWidgets('AC-46.8, redix-api #193 R22, R23, R30: an item lists every table its sheet prints, each with its entries and its columns, one without a name by its item\'s, and a contract with what remains of it (R32)', (tester) async {
    final opened = await openTables(tester);

    expect(text(tester, ItemTablesScreen.tableNameKey(opened.first)), 'الحفر');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.first)), 'en reports.entriesCount 0 · أعمدة المشتريات');
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.contract)), 'مقاول الحفر');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.contract)), 'en tables.isContract · en contracts.remaining 24,000.00 · en reports.entriesCount 0 · أعمدة العقود');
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
    final bone = api.addCategory('project-0', 'تكلفة العظم');
    api.addColumnSet('project-0', 'أعمدة المشتريات', forTables: ['expenses']);
    final item = api.addItem(bone, 'دفعات العظم');
    final method = api.addPaymentMethod('project-0', 'تحويل');
    api.addAccount('project-0', 'حساب المؤسسة', isMine: true);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.categoriesKey('project-0'));
    await open(tester, api, bone['id'] as String);
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.itemMenuKey(item['id'] as String))));
    await act(tester, api, () => tester.tap(find.byKey(CategoriesScreen.tablesKey)));

    await act(tester, api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await saveTable(tester, api, 'الجلاي');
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

  testWidgets('redix-api #193 R22, R23: a table is added with its name and the columns offered first, and renamed on other columns', (tester) async {
    final opened = await openTables(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ItemTablesScreen.addKey)));
    await saveTable(tester, opened.api, 'أسمنت');
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.item}/tables');
    expect(opened.api.sentStructureChanges.single.$2, {'setId': opened.set, 'name': 'أسمنت'});
    expect(text(tester, ItemTablesScreen.tableNameKey(idNamed(opened.api.tablesOf('project-0', opened.item), 'أسمنت'))), 'أسمنت');

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(TableFields.nameKey(0))).controller!.text, 'مواد');
    await pick(tester, opened.api, TableFields.setKey(0), TableFields.setOptionKey(0, opened.other));
    await saveTable(tester, opened.api, 'مواد بناء');
    expect(opened.api.sentStructureChanges.last.$1, 'PUT /projects/project-0/items/${opened.item}/tables/${opened.ids[0]}');
    expect(opened.api.sentStructureChanges.last.$2, {'setId': opened.other, 'name': 'مواد بناء'});
    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'مواد بناء');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.ids[0])), 'en reports.entriesCount 0 · أعمدة أخرى');
  });

  testWidgets('redix-api #193 R30: a table saved without a name shows its item\'s; one with only spaces too', (tester) async {
    final opened = await openTables(tester);

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(TableFields.nameKey(0))).decoration!.hintText, 'الحفر');
    await saveTable(tester, opened.api, '');

    expect(text(tester, ItemTablesScreen.tableNameKey(opened.ids[0])), 'الحفر');
  });

  testWidgets('redix-api #193 R24: a contract is changed from its own terms, and the contractor not chosen again is kept', (tester) async {
    final opened = await openTables(tester);

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.contract), ItemTablesScreen.editKey);
    expect(tester.widget<CheckboxListTile>(find.byKey(TableFields.contractKey(0))).value, isTrue);
    expect(text(tester, TableFields.contractorKey(0).label), 'مقاول الحفر');
    expect(tester.widget<TextField>(find.byKey(TableFields.valueKey(0))).controller!.text, '34000');
    await tester.enterText(find.byKey(TableFields.valueKey(0)), '36000');
    opened.api.structureAnswer = (status: 409, code: 'tableHasEntries');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$2, {'setId': opened.contracts, 'isContract': true, 'isOpenValue': false, 'value': 36000.0});
    expect(text(tester, ChangeDialog.messageKey), 'en categories.tableHasEntries');
  });

  testWidgets('AC-41.3, redix-api #193 R23: a table\'s menu opens its columns, and gives it columns of its own', (tester) async {
    final opened = await openTables(tester);

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.ids[0]), ItemTablesScreen.ownColumnsKey);
    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.item}/tables/${opened.ids[0]}/own-columns');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.ids[0])), 'en reports.entriesCount 0 · مواد');
    expect(text(tester, ItemTablesScreen.detailsKey(opened.ids[1])), 'en reports.entriesCount 0 · أعمدة المشتريات', reason: 'the other keeps the set they shared');

    await chooseFromMenu(tester, opened.api, ItemTablesScreen.menuKey(opened.contract), ItemTablesScreen.columnsKey);
    expect(text(tester, ScreenTitle.subjectKey), 'أعمدة العقود');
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

  testWidgets('an item with entries keeps its side, and the dialog says why', (tester) async {
    final opened = await openCategories(tester);
    await open(tester, opened.api, opened.bone);
    opened.api.structureAnswer = (status: 409, code: 'itemHasEntries');

    await choose(tester, opened.api, opened.steel, CategoriesScreen.changeSideKey);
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
    expect(find.byKey(CategoriesScreen.itemMenuKey(opened.digging)), findsNothing);
  });

  testWidgets('without the permission there is no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
    await openProject(tester, api);

    await showProjectSetting(tester, HomeScreen.categoriesKey('project-0'));
    expect(find.byKey(HomeScreen.categoriesKey('project-0')), findsNothing);
  });
}

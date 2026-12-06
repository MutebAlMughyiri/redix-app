// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/structure/items_screen.dart';
import 'package:redix/structure/table_dialog.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

/// UC-012, redix-api #196 R3, R7, R8, R24, R30, D29, G1, G10, G11: New table and a table's Edit, opened from Items - its name, whether it is a contract, and the
/// project's columns each in it or not and required or not.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  bool? ticked(WidgetTester tester, Key key) => tester.widget<Checkbox>(find.byKey(key)).value;

  bool isLocked(WidgetTester tester, Key key) => tester.widget<Checkbox>(find.byKey(key)).onChanged == null;

  Future<void> tap(WidgetTester tester, FakeApi api, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(find.byKey(key)));
  }

  /// A project whose item الحفر of العظم holds الحفر and دفان ticking an area besides the usual facts and a contract with مقاول الحفر, and المبيعات of its revenue
  /// holds بيع; opened on Items by
  /// whoever holds [permissions]. [columns] names each of the project's columns by what its row says.
  Future<({FakeApi api, String digging, String sale, List<String> tables, String contract, Map<String, String> columns})> openItems(
    WidgetTester tester, {
    List<String> permissions = managerAndFinance,
  }) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    final digging = api.addItem(api.addCategory('project-0', 'العظم'), 'الحفر', tables: ['دفان']);
    final sale = api.addItem(api.addCategory('project-0', 'المبيعات', isRevenue: true), 'بيع', isRevenue: true);
    api.addColumn(FakeApi.columnsPathOf('project-0', digging['id']! as String), 'المساحة', holds: 'number', isRequired: true);
    final contract = api.addContract('project-0', 'مقاول الحفر', itemName: 'الحفر', itemId: digging['id']! as String, value: 34000)['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.itemsKey('project-0'));
    return (
      api: api,
      digging: digging['id']! as String,
      sale: sale['id']! as String,
      tables: FakeApi.tableIdsOf(digging),
      contract: contract,
      columns: {for (final column in api.projectColumnsOf('project-0')) column['holds'] == 'number' ? 'area' : column['holds']! as String: column['id']! as String},
    );
  }

  testWidgets('redix-api #196 G10, G11: New table starts on the columns the API offers a new table of its item first, required as they are there', (tester) async {
    final opened = await openItems(tester);
    opened.api.newTableTicks = [
      {'columnId': opened.columns['area']!, 'isRequired': true},
      {'columnId': opened.columns['supplier']!, 'isRequired': false},
    ];

    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    expect(text(tester, ChangeDialog.titleKey), 'en tables.new');
    expect(opened.api.sentReads, contains('/projects/project-0/items/${opened.digging}/tables/new'));
    expect((ticked(tester, TableDialog.inTableKey(opened.columns['area']!)), ticked(tester, TableDialog.requiredKey(opened.columns['area']!))), (true, true));
    expect((ticked(tester, TableDialog.inTableKey(opened.columns['supplier']!)), ticked(tester, TableDialog.requiredKey(opened.columns['supplier']!))), (true, false));
    expect(ticked(tester, TableDialog.inTableKey(opened.columns['paymentMethod']!)), isFalse);
  });

  testWidgets('redix-api #196 R7, R8: the five fixed columns are in every table and locked there, the four besides the description required and locked', (tester) async {
    final opened = await openItems(tester);

    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    for (final fixed in ['entryDate', 'movement', 'entryAmount', 'account']) {
      final id = opened.columns[fixed]!;
      expect((ticked(tester, TableDialog.inTableKey(id)), isLocked(tester, TableDialog.inTableKey(id))), (true, true), reason: fixed);
      expect((ticked(tester, TableDialog.requiredKey(id)), isLocked(tester, TableDialog.requiredKey(id))), (true, true), reason: fixed);
    }
    final description = opened.columns['description']!;
    expect((ticked(tester, TableDialog.inTableKey(description)), isLocked(tester, TableDialog.inTableKey(description))), (true, true));
    expect((ticked(tester, TableDialog.requiredKey(description)), isLocked(tester, TableDialog.requiredKey(description))), (false, false));
  });

  testWidgets('redix-api #196 R3, R8: a column out of the table cannot be required; ticked in, it can, and taken out again it is required no more', (tester) async {
    final opened = await openItems(tester);
    final file = opened.columns['file']!;
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));
    expect(isLocked(tester, TableDialog.requiredKey(file)), isTrue);

    await tap(tester, opened.api, TableDialog.inTableKey(file));
    expect(isLocked(tester, TableDialog.requiredKey(file)), isFalse);
    await tap(tester, opened.api, TableDialog.requiredKey(file));
    expect(ticked(tester, TableDialog.requiredKey(file)), isTrue);

    await tap(tester, opened.api, TableDialog.inTableKey(file));
    expect((ticked(tester, TableDialog.requiredKey(file)), isLocked(tester, TableDialog.requiredKey(file))), (false, true));
  });

  testWidgets('redix-api #196 R3: Save sends the name and the columns ticked in the project\'s order, each required or not, and the table joins its item', (tester) async {
    final opened = await openItems(tester);
    final columns = opened.columns;
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    await tester.enterText(find.byKey(TableDialog.nameKey), 'أسمنت');
    await tap(tester, opened.api, TableDialog.inTableKey(columns['file']!));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/items/${opened.digging}/tables');
    expect(opened.api.sentStructureChanges.single.$2, {
      'name': 'أسمنت',
      'columns': [
        for (final (holds, isRequired) in [('entryDate', true), ('movement', true), ('entryAmount', true), ('description', false), ('account', true), ('file', false)])
          {'columnId': columns[holds], 'isRequired': isRequired},
      ],
    });
    expect(find.byKey(TableDialog.nameKey), findsNothing);
    expect(find.text('أسمنت'), findsOneWidget);
  });

  testWidgets("redix-api #193 R30: a table's name is hinted by its item's, and one saved with none shows its item's", (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    expect(tester.widget<TextField>(find.byKey(TableDialog.nameKey)).decoration!.hintText, 'الحفر');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$2['name'], '');
    expect(find.text('الحفر'), findsNWidgets(3), reason: 'the item, its first table and the new one');
  });

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    config.apply({'nameMaxLength': '4'});
    addTearDown(() => config.apply({}));
    await tester.enterText(find.byKey(TableDialog.nameKey), 'مواد البناء');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('a refused table stays in its dialog with why', (tester) async {
    final opened = await openItems(tester);
    opened.api.structureAnswer = (status: 409, code: 'projectFinished');
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en categories.projectFinished');
  });

  testWidgets("redix-api #196 R3: a table's chip opens it with its name and what it ticks, and Edit sends what changed", (tester) async {
    final opened = await openItems(tester);
    final second = opened.tables[1];

    await tap(tester, opened.api, ItemsScreen.chipKey(second));

    expect(text(tester, ChangeDialog.titleKey), 'en tables.edit');
    expect(tester.widget<TextField>(find.byKey(TableDialog.nameKey)).controller!.text, 'دفان');
    expect((ticked(tester, TableDialog.inTableKey(opened.columns['area']!)), ticked(tester, TableDialog.requiredKey(opened.columns['area']!))), (true, true));
    await tester.enterText(find.byKey(TableDialog.nameKey), 'ردم');
    await tap(tester, opened.api, TableDialog.requiredKey(opened.columns['area']!));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.digging}/tables/$second');
    final sent = opened.api.sentStructureChanges.single.$2;
    expect(sent['name'], 'ردم');
    expect((sent['columns'] as List<dynamic>).singleWhere((tick) => tick['columnId'] == opened.columns['area']), {'columnId': opened.columns['area'], 'isRequired': false});
    expect(find.text('ردم'), findsOneWidget);
  });

  testWidgets("redix-api #196 G1: a value unticked from a table whose entries hold it is said first, and saved by a second Save", (tester) async {
    final opened = await openItems(tester);
    final area = opened.columns['area']!;
    opened.api.columnUse[area] = (tables: 2, entries: 5);
    await tap(tester, opened.api, ItemsScreen.chipKey(opened.tables[1]));

    await tap(tester, opened.api, TableDialog.inTableKey(area));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentReads, contains('/projects/project-0/columns/$area/use'));
    expect(text(tester, ChangeDialog.messageKey), 'en tables.untickWarning المساحة 5');
    expect(opened.api.sentStructureChanges, isEmpty);

    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/items/${opened.digging}/tables/${opened.tables[1]}');
    expect(find.byKey(TableDialog.nameKey), findsNothing);
  });

  testWidgets('redix-api #196 G1: a value unticked that no entry of the table holds saves at once', (tester) async {
    final opened = await openItems(tester);
    opened.api.columnUse[opened.columns['area']!] = (tables: 2, entries: 0);
    await tap(tester, opened.api, ItemsScreen.chipKey(opened.tables[1]));

    await tap(tester, opened.api, TableDialog.inTableKey(opened.columns['area']!));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges, hasLength(1));
    expect(find.byKey(TableDialog.nameKey), findsNothing);
  });

  testWidgets("redix-api #193 R24: a table ticked a contract asks its contractor and its value, and is sent so", (tester) async {
    final opened = await openItems(tester);
    final contractor = opened.api.addSupplier('project-0', 'مقاول الحفر')['id']! as String;
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));
    expect(find.byKey(TableDialog.contractorKey), findsNothing);

    await tap(tester, opened.api, TableDialog.contractKey);
    await tap(tester, opened.api, TableDialog.contractorKey);
    await act(tester, opened.api, () => tester.tap(find.byKey(SupplierPicker.rowKey(contractor))));
    expect(text(tester, TableDialog.contractorKey.label), 'مقاول الحفر');
    await tester.enterText(find.byKey(TableDialog.valueKey), '34,000');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['isContract'], sent['supplierId'], sent['isOpenValue'], sent['value']), (true, contractor, false, 34000.0));
  });

  testWidgets('redix-api #193 R24: a contract of open value asks no value; a value missing or zero is refused in the dialog, and nothing is sent', (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));
    await tap(tester, opened.api, TableDialog.contractKey);

    for (final value in ['', '0']) {
      await tester.enterText(find.byKey(TableDialog.valueKey), value);
      await tap(tester, opened.api, ChangeDialog.saveKey);
      expect(text(tester, ChangeDialog.messageKey), 'en categories.invalidValue', reason: '«$value»');
    }
    expect(opened.api.sentStructureChanges, isEmpty);

    await tap(tester, opened.api, TableDialog.openValueKey);
    expect(find.byKey(TableDialog.valueKey), findsNothing);
    await tap(tester, opened.api, ChangeDialog.saveKey);
    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['isOpenValue'], sent.containsKey('value')), (true, false));
  });

  testWidgets("redix-api #193 R24: a contract opens on its own terms, its contractor kept unless another is chosen", (tester) async {
    final opened = await openItems(tester);
    final contract = opened.contract;

    await tap(tester, opened.api, ItemsScreen.chipKey(contract));
    expect(tester.widget<CheckboxListTile>(find.byKey(TableDialog.contractKey)).value, isTrue);
    expect(text(tester, TableDialog.contractorKey.label), 'مقاول الحفر');
    expect(tester.widget<TextField>(find.byKey(TableDialog.valueKey)).controller!.text, '34000');
    await tester.enterText(find.byKey(TableDialog.valueKey), '36000');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    final sent = opened.api.sentStructureChanges.single;
    expect(sent.$1, 'PUT /projects/project-0/items/${opened.digging}/tables/$contract');
    expect((sent.$2['isContract'], sent.$2.containsKey('supplierId'), sent.$2['value']), (true, false, 36000.0));
  });

  testWidgets("redix-api #193 G25: a revenue item's table is never a contract", (tester) async {
    final opened = await openItems(tester);

    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.sale));

    expect(find.byKey(TableDialog.contractKey), findsNothing);
  });

  testWidgets('redix-api #193 D29: whoever does not keep the settings finds the contract tick gray', (tester) async {
    final opened = await openItems(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'manageSettings') permission]);

    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    final contract = tester.widget<CheckboxListTile>(find.byKey(TableDialog.contractKey));
    expect(contract.value, isFalse);
    expect(contract.onChanged, isNull);
  });

  testWidgets('redix-api #196 R3: a column missing is added on Columns, which the dialog opens', (tester) async {
    final opened = await openItems(tester);
    await tap(tester, opened.api, ItemsScreen.newTableKey(opened.digging));

    await tap(tester, opened.api, TableDialog.missingColumnKey);

    expect(find.byKey(TableDialog.nameKey), findsNothing);
    expect(text(tester, ScreenTitle.titleKey), 'en columns.title');
    expect(find.byKey(ColumnsScreen.addKey), findsOneWidget);
  });
}

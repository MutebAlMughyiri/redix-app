// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/columns.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/new_list_dialog.dart';
import 'package:redix/structure/set_column.dart';
import 'package:redix/structure/set_columns_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// A set of a project, used by three tables, holding a description, an area and a list of its own between the fixed columns and the amount, opened as far as its columns.
  Future<({FakeApi api, String path, List<String> fixed, String date, String movement, String amount, String description, String area, String list, String listId})> openColumns(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
  }) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final set = api.addColumnSet('project-0', 'أعمدة المشتريات', tables: 3)['id']! as String;
    final list = api.addList('project-0', 'الجهة', choices: [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-west', 'غرب')]);
    final path = Columns.pathOf('project-0', set);
    api.columns[path] = [];
    final date = api.addColumn(path, 'التاريخ', holds: 'entryDate', isRequired: true, showInReports: true);
    final movement = api.addColumn(path, 'نوع الحركة', holds: 'movement', isRequired: true, showInReports: true);
    final account = api.addColumn(path, 'الحساب', holds: 'account', isRequired: true, showInReports: true);
    final description = api.addColumn(path, 'الوصف', holds: 'description');
    final area = api.addColumn(path, 'المساحة م²', holds: 'number', isRequired: true, showInReports: true);
    final side = api.addColumn(path, 'الجهة', holds: 'list', listId: list['id']! as String, choices: list['choices']! as List<Map<String, Object>>);
    final amount = api.addColumn(path, 'المبلغ', holds: 'entryAmount', isRequired: true, showInReports: true);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.columnSetsKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.rowKey('columnSets', set).body)));
    return (
      api: api,
      path: path,
      fixed: [for (final column in [date, movement, account, amount]) column['id']! as String],
      date: date['id']! as String,
      movement: movement['id']! as String,
      amount: amount['id']! as String,
      description: description['id']! as String,
      area: area['id']! as String,
      list: side['id']! as String,
      listId: list['id']! as String,
    );
  }

  /// The id the API gave the column named [name] at [path].
  String columnNamed(FakeApi api, String path, String name) => api.columns[path]!.singleWhere((column) => column['name'] == name)['id']! as String;

  Future<void> tap(WidgetTester tester, FakeApi api, Key key) => act(tester, api, () => tester.tap(find.byKey(key)));

  /// Types [name] and saves the dialog on screen.
  Future<void> save(WidgetTester tester, FakeApi api, String name) async {
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), name);
    await tap(tester, api, ChangeDialog.saveKey);
  }

  bool isOn(WidgetTester tester, Key key) => tester.widget<FilterChip>(find.byKey(key)).selected;

  bool isOffered(WidgetTester tester, String value) => tester.widget<ActionChip>(find.byKey(SetColumnsScreen.addKey(value))).onPressed != null;

  Future<void> drag(WidgetTester tester, FakeApi api, Key handle, double by) => act(tester, api, () async {
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(handle)));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(Offset(0, by));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
  });

  testWidgets('AC-41.5: a set opens on its columns, under its name, in order', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, ScreenTitle.titleKey), 'en columns.title');
    expect(text(tester, ScreenTitle.subjectKey), 'أعمدة المشتريات');
    expect(text(tester, SetColumnsScreen.nameKey(opened.date)), 'التاريخ');
    expect(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.date))).dy, lessThan(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.area))).dy));
  });

  testWidgets('redix-api #193 R59: the page says how many tables use the set, and nothing while none does', (tester) async {
    final opened = await openColumns(tester);
    expect(text(tester, SetColumnsScreen.usedByKey), 'en columns.usedBy 3');

    opened.api.columnSets['project-0']!.single['tables'] = 0;
    await pressBack(tester, opened.api);
    await tap(tester, opened.api, NamedListScreen.rowKey('columnSets', opened.api.columnSets['project-0']!.single['id']! as String).body);
    expect(find.byKey(SetColumnsScreen.usedByKey), findsNothing);
  });

  testWidgets('redix-api #193 R56: a row says what the column holds, its list by name, and its switches whether entry requires it and whether it prints', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, SetColumnsScreen.detailsKey(opened.date)), 'en columns.typeEntryDate');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.movement)), 'en columns.typeMovement');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.description)), 'en columns.typeDescription');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.list)), 'en columns.typeList: الجهة');
    for (final (column, isRequired, showInReports) in [(opened.description, false, false), (opened.area, true, true)]) {
      expect((isOn(tester, SetColumnsScreen.requiredKey(column)), isOn(tester, SetColumnsScreen.reportsKey(column))), (isRequired, showInReports));
    }
  });

  testWidgets('AC-41.2, redix-api #193 R7, R47, R60: the date, the movement type, the account and the amount are marked fixed, with no switch and no swipe; every other column has them', (tester) async {
    final opened = await openColumns(tester);

    for (final fixed in opened.fixed) {
      expect(text(tester, SetColumnsScreen.chipKey(fixed)), 'en columns.fixed');
      for (final key in [SetColumnsScreen.rowKey(fixed).bar, SetColumnsScreen.requiredKey(fixed), SetColumnsScreen.reportsKey(fixed)]) {
        expect(find.byKey(key), findsNothing, reason: '$key');
      }
    }
    for (final other in [opened.description, opened.area, opened.list]) {
      expect(find.byKey(SetColumnsScreen.chipKey(other)), findsNothing);
      for (final key in [SetColumnsScreen.rowKey(other).bar, SetColumnsScreen.requiredKey(other), SetColumnsScreen.reportsKey(other)]) {
        expect(find.byKey(key), findsOneWidget, reason: '$key');
      }
    }
  });

  testWidgets('redix-api #193 R51: one tap adds a part of the entry with its name ready, and it turns gray', (tester) async {
    final opened = await openColumns(tester);
    expect((isOffered(tester, 'supplier'), isOffered(tester, 'description')), (true, false));
    expect(tester.widget<ActionChip>(find.byKey(SetColumnsScreen.addKey('description'))).tooltip, 'en columns.holdsTaken');

    await tap(tester, opened.api, SetColumnsScreen.addKey('supplier'));

    expect(opened.api.sentStructureChanges.single.$1, opened.path);
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'en columns.nameSupplier', 'holds': 'supplier', 'isRequired': false, 'showInReports': true});
    expect(text(tester, SetColumnsScreen.nameKey(columnNamed(opened.api, opened.path, 'en columns.nameSupplier'))), 'en columns.nameSupplier');
    expect(isOffered(tester, 'supplier'), isFalse);
  });

  testWidgets('redix-api #193 R51: the parts of the entry are offered, none of the fixed ones among them', (tester) async {
    await openColumns(tester);

    expect(text(tester, SetColumnsScreen.addersTitleKey), 'en columns.new');
    for (final (key, title) in [(SetColumnsScreen.partsKey, 'en columns.holdsEntry'), (SetColumnsScreen.valuesKey, 'en columns.holdsValues'), (SetColumnsScreen.listsKey, 'en columns.holdsLists')]) {
      expect(text(tester, key), title);
    }
    for (final part in ['description', 'supplier', 'paymentMethod', 'file', 'agreement', 'text', 'number', 'money', 'date', 'list']) {
      expect(find.byKey(SetColumnsScreen.addKey(part)), findsOneWidget, reason: part);
    }
    for (final fixed in ['entryDate', 'movement', 'account', 'entryAmount']) {
      expect(find.byKey(SetColumnsScreen.addKey(fixed)), findsNothing, reason: fixed);
    }
  });

  testWidgets('AC-41.1, redix-api #193 R52: a value asks its name alone, and is added as often as it is needed', (tester) async {
    final opened = await openColumns(tester);

    for (final (value, name) in [('text', 'الملاحظة'), ('number', 'العدد'), ('money', 'سعر الوحدة'), ('date', 'تاريخ الاستلام'), ('text', 'رقم أمر الشراء')]) {
      await tap(tester, opened.api, SetColumnsScreen.addKey(value));
      await save(tester, opened.api, name);

      expect(opened.api.sentStructureChanges.last.$2, {'name': name, 'holds': value, 'isRequired': false, 'showInReports': true});
      expect(text(tester, SetColumnsScreen.nameKey(columnNamed(opened.api, opened.path, name))), name);
      expect(isOffered(tester, value), isTrue);
    }
  });

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, SetColumnsScreen.addKey('text'));
    await save(tester, opened.api, ' ');

    expect(text(tester, ChangeDialog.messageKey), 'en columns.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('a refused column says why: in its dialog, or over the page when a tap adds it', (tester) async {
    final opened = await openColumns(tester);
    opened.api.structureAnswer = (status: 409, code: 'columnNameTaken');

    await tap(tester, opened.api, SetColumnsScreen.addKey('text'));
    await save(tester, opened.api, 'الوصف');
    expect(text(tester, ChangeDialog.messageKey), 'en columns.columnNameTaken');
    await tap(tester, opened.api, ChangeDialog.cancelKey);

    await tap(tester, opened.api, SetColumnsScreen.addKey('supplier'));
    expect(text(tester, messageKeyOf('columns.columnNameTaken').label), 'en columns.columnNameTaken');
  });

  testWidgets('redix-api #193 R53: a list of the project is added by one tap, and is gray once the set offers it', (tester) async {
    final opened = await openColumns(tester);
    final other = opened.api.addList('project-0', 'الدور')['id']! as String;
    await pressBack(tester, opened.api);
    await tap(tester, opened.api, NamedListScreen.rowKey('columnSets', opened.api.columnSets['project-0']!.single['id']! as String).body);
    expect((isOffered(tester, opened.listId), isOffered(tester, other)), (false, true));

    await tap(tester, opened.api, SetColumnsScreen.addKey(other));

    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الدور', 'holds': 'list', 'listId': other, 'isRequired': false, 'showInReports': true});
    expect(text(tester, SetColumnsScreen.detailsKey(columnNamed(opened.api, opened.path, 'الدور'))), 'en columns.typeList: الدور');
    expect(isOffered(tester, other), isFalse);
  });

  testWidgets('redix-api #193 R53: a new list is made there with its choices, the empty ones left out, and its column is added with it', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, SetColumnsScreen.addKey('list'));
    expect(text(tester, NewListDialog.choicesKey), 'en columns.choices');
    await tester.enterText(find.byKey(NewListDialog.choiceKey(0)), 'أرضي');
    await tap(tester, opened.api, NewListDialog.anotherKey);
    await tester.enterText(find.byKey(NewListDialog.choiceKey(2)), 'أول');
    await save(tester, opened.api, 'الدور');

    expect(opened.api.sentStructureChanges.single.$1, '${opened.path}/list');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الدور', 'choices': ['أرضي', 'أول']});
    expect(text(tester, SetColumnsScreen.detailsKey(columnNamed(opened.api, opened.path, 'الدور'))), 'en columns.typeList: الدور');
    final added = opened.api.lists['project-0']!.last['id']! as String;
    expect(isOffered(tester, added), isFalse, reason: 'it joins the lists, held already');
  });

  testWidgets('redix-api #193 R53: a new list refused stays in its dialog with why, a name the naming rule refuses with nothing sent', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, SetColumnsScreen.addKey('list'));
    await save(tester, opened.api, ' ');
    expect(text(tester, ChangeDialog.messageKey), 'en lists.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);

    for (final code in ['listNameTaken', 'choiceNameTaken', 'columnNameTaken']) {
      opened.api.structureAnswer = (status: 409, code: code);
      await save(tester, opened.api, 'الجهة');
      expect(text(tester, ChangeDialog.messageKey), 'en lists.$code');
    }
  });

  testWidgets('redix-api #193 R7: every column, a fixed one too, is renamed by a tap, keeping its switches', (tester) async {
    final opened = await openColumns(tester);

    for (final (column, name, isRequired, showInReports) in [(opened.date, 'تاريخ الفاتورة', true, true), (opened.description, 'البيان', false, false)]) {
      await tap(tester, opened.api, SetColumnsScreen.rowKey(column).body);
      await save(tester, opened.api, name);

      expect(opened.api.sentStructureChanges.last.$1, 'PUT ${opened.path}/$column');
      expect(opened.api.sentStructureChanges.last.$2, {'name': name, 'isRequired': isRequired, 'showInReports': showInReports});
      expect(text(tester, SetColumnsScreen.nameKey(column)), name);
    }
  });

  testWidgets('redix-api #193 R56: one tap on the row makes a column required, another prints it, and each is saved at once', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, SetColumnsScreen.requiredKey(opened.description));
    expect(opened.api.sentStructureChanges.last.$2, {'name': 'الوصف', 'isRequired': true, 'showInReports': false});
    await tap(tester, opened.api, SetColumnsScreen.reportsKey(opened.description));
    expect(opened.api.sentStructureChanges.last.$2, {'name': 'الوصف', 'isRequired': true, 'showInReports': true});

    expect((isOn(tester, SetColumnsScreen.requiredKey(opened.description)), isOn(tester, SetColumnsScreen.reportsKey(opened.description))), (true, true));
  });

  testWidgets('a refused switch says why and stays as it was', (tester) async {
    final opened = await openColumns(tester);
    opened.api.structureAnswer = (status: 409, code: 'projectFinished');

    await tap(tester, opened.api, SetColumnsScreen.requiredKey(opened.description));

    expect(text(tester, messageKeyOf('columns.projectFinished').label), 'en columns.projectFinished');
    expect(isOn(tester, SetColumnsScreen.requiredKey(opened.description)), isFalse);
  });

  testWidgets('redix-api #193 R55: the page shows the table as a report prints it, its printed columns alone, an amount added and one taken out', (tester) async {
    final opened = await openColumns(tester);
    String cell(MovementType movement, String column) => text(tester, SetColumnsScreen.printedCellKey(movement, column));

    expect(text(tester, SetColumnsScreen.printedTitleKey), 'en columns.asPrinted');
    for (final printed in [...opened.fixed, opened.area]) {
      expect(find.byKey(SetColumnsScreen.printedHeadKey(printed)), findsOneWidget, reason: printed);
    }
    for (final unprinted in [opened.description, opened.list]) {
      expect(find.byKey(SetColumnsScreen.printedHeadKey(unprinted)), findsNothing, reason: unprinted);
    }
    expect((cell(MovementType.plus, opened.movement), cell(MovementType.plus, opened.amount)), ('en movement.plus', '100.00'));
    expect((cell(MovementType.minus, opened.movement), cell(MovementType.minus, opened.amount)), ('en movement.minus', '(100.00)'));
    expect(cell(MovementType.plus, opened.area), '…');

    await tap(tester, opened.api, SetColumnsScreen.reportsKey(opened.list));
    expect(text(tester, SetColumnsScreen.printedHeadKey(opened.list)), 'الجهة');
  });

  testWidgets('redix-api #102: a swipe deletes a column; a short one deletes nothing', (tester) async {
    final opened = await openColumns(tester);

    await swipeToAsk(tester, opened.api, SetColumnsScreen.rowKey(opened.area), share: 0.2);
    expect(opened.api.sentStructureChanges, isEmpty);

    await swipeToRemove(tester, opened.api, SetColumnsScreen.rowKey(opened.area));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(opened.api.sentStructureChanges.single.$1, 'DELETE ${opened.path}/${opened.area}');
    expect(find.byKey(SetColumnsScreen.nameKey(opened.area)), findsNothing);
  });

  testWidgets('redix-api #193 R7, G1: a value\'s column asks, before it goes, how many tables and entries lose its value', (tester) async {
    final opened = await openColumns(tester);
    opened.api.columnUse[opened.area] = (tables: 3, entries: 12);
    final row = SetColumnsScreen.rowKey(opened.area);

    await swipeToAsk(tester, opened.api, row);

    expect(opened.api.sentReads, contains('${opened.path}/${opened.area}/use'));
    expect(text(tester, row.question.label), 'en columns.removeValues المساحة م² 3 12');
  });

  testWidgets('redix-api #193 R7, G1: a fact\'s column says its entries keep it', (tester) async {
    final opened = await openColumns(tester);
    opened.api.columnUse[opened.description] = (tables: 1, entries: 4);

    await swipeToAsk(tester, opened.api, SetColumnsScreen.rowKey(opened.description));

    expect(text(tester, SetColumnsScreen.rowKey(opened.description).question.label), 'en columns.removeFact الوصف 4');
  });

  testWidgets('a column whose use the API could not count is asked about plainly', (tester) async {
    final opened = await openColumns(tester);
    final row = SetColumnsScreen.rowKey(opened.area);
    opened.api.online = false;

    await swipeToAsk(tester, opened.api, row);

    expect(text(tester, row.question.label), 'en swipe.question');
  });

  testWidgets('a refused delete shows why', (tester) async {
    final opened = await openColumns(tester);
    opened.api.structureAnswer = (status: 409, code: 'fixedColumn');

    await swipeToRemove(tester, opened.api, SetColumnsScreen.rowKey(opened.description));

    expect(text(tester, messageKeyOf('columns.fixedColumn').label), 'en columns.fixedColumn');
    expect(find.byKey(SetColumnsScreen.nameKey(opened.description)), findsOneWidget);
  });

  testWidgets('dragging a column sends the new order and it stays', (tester) async {
    final opened = await openColumns(tester);

    await drag(tester, opened.api, SetColumnsScreen.handleKey(opened.date), 300);

    expect(opened.api.sentStructureChanges.single.$1, '${opened.path}/reorder');
    expect((opened.api.sentStructureChanges.single.$2['ids'] as List<dynamic>).first, opened.movement);
    expect(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.movement))).dy, lessThan(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.date))).dy));
  });

  testWidgets('a list that cannot be read offers to try again', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    final set = api.addColumnSet('project-0', 'أعمدة المشتريات')['id']! as String;
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.columnSetsKey('project-0'));
    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.rowKey('columnSets', set).body)));

    expect(text(tester, ApiListBody.messageKey), 'en columns.loadFailed');
  });

  testWidgets('a finished project shows its columns with nothing to change', (tester) async {
    final opened = await openColumns(tester, status: 'finished');

    expect(text(tester, SetColumnsScreen.nameKey(opened.date)), 'التاريخ');
    expect(find.byKey(SetColumnsScreen.chipKey(opened.date)), findsOneWidget);
    for (final value in ['supplier', 'text', 'list']) {
      expect(isOffered(tester, value), isFalse, reason: value);
    }
    expect(find.byKey(SetColumnsScreen.hintKey), findsNothing);
    expect(find.byKey(SetColumnsScreen.handleKey(opened.date)), findsNothing);
    expect(tester.widget<FilterChip>(find.byKey(SetColumnsScreen.requiredKey(opened.area))).onSelected, isNull);
    expect(tester.widget<ListTile>(find.byKey(SetColumnsScreen.rowKey(opened.area).body)).onTap, isNull);
    expect(find.byKey(SetColumnsScreen.rowKey(opened.area).bar), findsNothing);
  });

  testWidgets('redix-api #193 R8: what each column holds has a word of its own', (tester) async {
    expect({for (final holds in ColumnHolds.values) holds.wordKey}, hasLength(ColumnHolds.values.length));
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/column_dialog.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/structure/project_column.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/bottom_button.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

/// UC-013, redix-api #196 R2, R7, D2 to D6, G2 to G4: Columns, the project's columns in one order, and the dialog adding or changing one.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<void> tap(WidgetTester tester, FakeApi api, Key key) => act(tester, api, () => tester.tap(find.byKey(key)));

  /// A project whose columns are the fixed ones and the usual facts, then an area and a list of sides, the item الحفر's table ticking the area; opened on Columns.
  Future<({FakeApi api, String path, Map<String, String> ids})> openColumns(WidgetTester tester, {String status = 'active', List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final item = api.addItem(api.addCategory('project-0', 'الأعمال'), 'الحفر');
    final path = FakeApi.columnsPathOf('project-0', item['id']! as String);
    api.addColumn(path, 'المساحة', holds: 'number', showInReports: true);
    api.projectColumnsOf('project-0').add({
      'id': 'column-side',
      'key': 'custom.side',
      'name': 'الجهة',
      'holds': 'list',
      'isRequired': false,
      'showInReports': false,
      'choices': [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-west', 'غرب', isOffered: false)],
    });
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.columnsKey('project-0'));
    return (api: api, path: path, ids: {for (final column in api.projectColumnsOf('project-0')) column['name']! as String: column['id']! as String});
  }

  testWidgets('redix-api #196 R2, D3: Columns opens on the project\'s columns in their one order, under its name, saying the order is every table\'s', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, ScreenTitle.titleKey), 'en columns.title');
    expect(text(tester, ScreenTitle.subjectKey), 'مشروع A');
    expect(text(tester, ColumnsScreen.hintKey), 'en columns.hint');
    final tops = [for (final name in ['التاريخ', 'الوصف', 'المساحة', 'الجهة']) tester.getTopLeft(find.byKey(ColumnsScreen.rowKey(opened.ids[name]!))).dy];
    expect(tops, orderedEquals([...tops]..sort()));
  });

  testWidgets('UC-013: a row says what the column holds, a list with its choices, whether reports print it and how many tables tick it', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, ColumnsScreen.detailsKey(opened.ids['المساحة']!)), 'en columns.typeNumber · en columns.inReports · en reports.tablesCount 1');
    expect(text(tester, ColumnsScreen.detailsKey(opened.ids['الجهة']!)), 'en columns.typeList: شرق · غرب · en reports.tablesCount 0');
  });

  testWidgets('redix-api #196 R7: the five fixed columns are marked fixed and cannot be swiped away; any other column has no mark and can', (tester) async {
    final opened = await openColumns(tester);

    for (final fixed in ['التاريخ', 'الوصف', 'نوع الحركة', 'الحساب', 'المبلغ']) {
      expect(text(tester, ColumnsScreen.fixedKey(opened.ids[fixed]!)), 'en columns.fixed', reason: fixed);
      expect(find.byKey(ColumnsScreen.rowKey(opened.ids[fixed]!).bar), findsNothing, reason: fixed);
    }
    for (final other in ['المورد', 'المساحة', 'الجهة']) {
      expect(find.byKey(ColumnsScreen.fixedKey(opened.ids[other]!)), findsNothing, reason: other);
      expect(find.byKey(ColumnsScreen.rowKey(opened.ids[other]!).bar), findsOneWidget, reason: other);
    }
  });

  testWidgets('redix-api #196 R2: New column sends its name, what it holds and whether reports print it, and it joins the list', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, ColumnsScreen.addKey);
    await tester.enterText(find.byKey(ColumnDialog.nameKey), 'العدد');
    await tap(tester, opened.api, ColumnDialog.holdsKey);
    await tap(tester, opened.api, ColumnDialog.holdsOptionKey(ColumnHolds.number));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/columns');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'العدد', 'holds': 'number', 'showInReports': true});
    expect(find.byKey(ColumnDialog.nameKey), findsNothing);
    expect(find.text('العدد'), findsOneWidget);
  });

  testWidgets('redix-api #196 G4: a fact the project holds a column of is not offered again; every value always is', (tester) async {
    final opened = await openColumns(tester);
    opened.api.projectColumnsOf('project-0').removeWhere((column) => column['holds'] == 'file');
    await tap(tester, opened.api, ColumnsScreen.addKey);

    await tap(tester, opened.api, ColumnDialog.holdsKey);

    for (final kind in [ColumnHolds.text, ColumnHolds.number, ColumnHolds.money, ColumnHolds.date, ColumnHolds.list]) {
      expect(find.byKey(ColumnDialog.holdsOptionKey(kind)), findsWidgets, reason: kind.name);
    }
    for (final held in [ColumnHolds.supplier, ColumnHolds.paymentMethod, ColumnHolds.agreement]) {
      expect(find.byKey(ColumnDialog.holdsOptionKey(held)), findsNothing, reason: held.name);
    }
  });

  testWidgets('redix-api #196 D4: a new list column is sent with its choices in order, an empty one left out, and one taken away is not sent', (tester) async {
    final opened = await openColumns(tester);
    await tap(tester, opened.api, ColumnsScreen.addKey);
    await tester.enterText(find.byKey(ColumnDialog.nameKey), 'الطابق');
    await tap(tester, opened.api, ColumnDialog.holdsKey);
    await tap(tester, opened.api, ColumnDialog.holdsOptionKey(ColumnHolds.list));

    await tester.enterText(find.byKey(ColumnDialog.choiceNameKey(0)), 'الأرضي');
    for (final at in [1, 2, 3]) {
      await tap(tester, opened.api, ColumnDialog.addChoiceKey);
      await tester.enterText(find.byKey(ColumnDialog.choiceNameKey(at)), ['', 'الأول', 'السطح'][at - 1]);
    }
    await tap(tester, opened.api, ColumnDialog.choiceRemoveKey(3));
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$2, {'name': 'الطابق', 'holds': 'list', 'showInReports': true, 'choices': ['الأرضي', 'الأول']});
  });

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openColumns(tester);
    await tap(tester, opened.api, ColumnsScreen.addKey);

    await tester.enterText(find.byKey(ColumnDialog.nameKey), '   ');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en columns.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('a refused column stays in its dialog with why', (tester) async {
    final opened = await openColumns(tester);
    opened.api.structureAnswer = (status: 409, code: 'columnNameTaken');
    await tap(tester, opened.api, ColumnsScreen.addKey);

    await tester.enterText(find.byKey(ColumnDialog.nameKey), 'المساحة');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(text(tester, ChangeDialog.messageKey), 'en columns.columnNameTaken');
  });

  testWidgets('redix-api #196 D6, G2: a tap opens a column with its name and the tables a change reaches; what it holds is said, not chosen, and the name is saved', (tester) async {
    final opened = await openColumns(tester);
    final area = opened.ids['المساحة']!;

    await tap(tester, opened.api, ColumnsScreen.rowKey(area).body);

    expect(tester.widget<TextField>(find.byKey(ColumnDialog.nameKey)).controller!.text, 'المساحة');
    expect(text(tester, ColumnDialog.usedByKey), 'en columns.usedBy الحفر');
    expect(text(tester, ColumnDialog.holdsKey), 'en columns.typeNumber');
    expect(find.byType(DropdownButtonFormField<ColumnHolds>), findsNothing);

    await tester.enterText(find.byKey(ColumnDialog.nameKey), 'المساحة م²');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect(opened.api.sentStructureChanges.single.$1, 'PUT /projects/project-0/columns/$area');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'المساحة م²', 'showInReports': true});
  });

  testWidgets('redix-api #196 G2: a column no table ticks names none', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, ColumnsScreen.rowKey(opened.ids['الجهة']!).body);

    expect(find.byKey(ColumnDialog.usedByKey), findsNothing);
  });

  testWidgets('redix-api #196 D4: a list column\'s held choice renamed and another offered again are sent, a new one added, and one unchanged is not sent', (tester) async {
    final opened = await openColumns(tester);
    final side = opened.ids['الجهة']!;
    await tap(tester, opened.api, ColumnsScreen.rowKey(side).body);

    await tester.enterText(find.byKey(ColumnDialog.choiceNameKey(0)), 'الشرق');
    await tap(tester, opened.api, ColumnDialog.choiceOfferedKey(1));
    await tester.enterText(find.byKey(ColumnDialog.choiceNameKey(2)), 'الشمال');
    await tap(tester, opened.api, ChangeDialog.saveKey);

    expect([for (final (path, _) in opened.api.sentStructureChanges) path], [
      'PUT /projects/project-0/columns/$side',
      'PUT /projects/project-0/columns/$side/choices/choice-east',
      'PUT /projects/project-0/columns/$side/choices/choice-west',
      '/projects/project-0/columns/$side/choices',
    ]);
    expect([for (final (_, body) in opened.api.sentStructureChanges) body], [
      {'name': 'الجهة', 'showInReports': false},
      {'name': 'الشرق', 'isOffered': true},
      {'name': 'غرب', 'isOffered': true},
      {'name': 'الشمال'},
    ]);
  });

  testWidgets('redix-api #196 R7: a fixed column is always printed, its tick locked', (tester) async {
    final opened = await openColumns(tester);

    await tap(tester, opened.api, ColumnsScreen.rowKey(opened.ids['التاريخ']!).body);

    final reports = tester.widget<CheckboxListTile>(find.byKey(ColumnDialog.reportsKey));
    expect(reports.value, isTrue);
    expect(reports.onChanged, isNull);
  });

  testWidgets('redix-api #196 G3: a value column asks, before it goes, how many tables and entries lose its value', (tester) async {
    final opened = await openColumns(tester);
    final area = opened.ids['المساحة']!;
    opened.api.columnUse[area] = (tables: 1, entries: 12);

    await swipeToAsk(tester, opened.api, ColumnsScreen.rowKey(area));

    expect(opened.api.sentReads, contains('/projects/project-0/columns/$area/use'));
    expect(text(tester, ColumnsScreen.rowKey(area).question.label), 'en columns.removeValues المساحة 1 12');
  });

  testWidgets("redix-api #196 G3: a fact's column says its entries keep it", (tester) async {
    final opened = await openColumns(tester);
    final supplier = opened.ids['المورد']!;
    opened.api.columnUse[supplier] = (tables: 2, entries: 4);

    await swipeToAsk(tester, opened.api, ColumnsScreen.rowKey(supplier));

    expect(text(tester, ColumnsScreen.rowKey(supplier).question.label), 'en columns.removeFact المورد 4');
  });

  testWidgets('a column whose use the API could not count is asked about plainly', (tester) async {
    final opened = await openColumns(tester);
    final row = ColumnsScreen.rowKey(opened.ids['المساحة']!);
    opened.api.online = false;

    await swipeToAsk(tester, opened.api, row);

    expect(text(tester, row.question.label), 'en swipe.question');
  });

  testWidgets('redix-api #196 G3: a swipe removes a column from the project; a short one removes nothing', (tester) async {
    final opened = await openColumns(tester);
    final area = opened.ids['المساحة']!;

    await swipeToAsk(tester, opened.api, ColumnsScreen.rowKey(area), share: 0.2);
    expect(opened.api.sentStructureChanges, isEmpty);

    await swipeToRemove(tester, opened.api, ColumnsScreen.rowKey(area));

    expect(opened.api.sentStructureChanges.single.$1, 'DELETE /projects/project-0/columns/$area');
    expect(find.byKey(ColumnsScreen.nameKey(area)), findsNothing);
  });

  testWidgets('a refused removal shows why, and the column stays', (tester) async {
    final opened = await openColumns(tester);
    final area = opened.ids['المساحة']!;
    opened.api.structureAnswer = (status: 409, code: 'fixedColumn');

    await swipeToRemove(tester, opened.api, ColumnsScreen.rowKey(area));

    expect(text(tester, messageKeyOf('columns.fixedColumn').label), 'en columns.fixedColumn');
    expect(find.byKey(ColumnsScreen.nameKey(area)), findsOneWidget);
  });

  testWidgets('redix-api #196 D3: dragging a column sends the new order and it stays', (tester) async {
    final opened = await openColumns(tester);
    final date = opened.ids['التاريخ']!;

    await act(tester, opened.api, () async {
      final gesture = await tester.startGesture(tester.getCenter(find.byKey(ColumnsScreen.handleKey(date))));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, 300));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
    });

    expect(opened.api.sentStructureChanges.single.$1, '/projects/project-0/columns/reorder');
    expect((opened.api.sentStructureChanges.single.$2['ids'] as List<dynamic>).first, opened.ids['نوع الحركة']);
  });

  testWidgets('a list that cannot be read offers to try again', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    api.online = false;

    await scrollAndTap(tester, api, HomeScreen.columnsKey('project-0'));

    expect(text(tester, ApiListBody.messageKey), 'en columns.loadFailed');
  });

  testWidgets('a finished project shows its columns with nothing to change: no handle, New column gray, and a tap opens nothing', (tester) async {
    final opened = await openColumns(tester, status: 'finished');
    final area = opened.ids['المساحة']!;

    expect(find.byKey(ColumnsScreen.handleKey(area)), findsNothing);
    expect(find.byKey(ColumnsScreen.hintKey), findsNothing);
    expect(tester.widget<FilledButton>(find.byKey(ColumnsScreen.addKey)).onPressed, isNull);
    await tap(tester, opened.api, ColumnsScreen.rowKey(area).body);
    expect(find.byKey(ColumnDialog.nameKey), findsNothing);
    expect(find.byKey(BottomButton.barKey), findsOneWidget);
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/columns.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/set_column.dart';
import 'package:redix/structure/set_columns_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// A set of a project holding the date, the amount, a description, an account and an area of its own, opened as far as its columns.
  Future<({FakeApi api, String path, String date, String amount, String description, String account, String area, String list})> openColumns(
    WidgetTester tester, {
    String status = 'active',
    List<String> permissions = managerAndFinance,
  }) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    final set = api.addColumnSet('project-0', 'أعمدة المشتريات')['id']! as String;
    final list = api.addList('project-0', 'الجهة', choices: [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-back', 'مرتجع', sign: 'minus')]);
    final path = Columns.pathOf('project-0', set);
    api.columns[path] = [];
    final date = api.addColumn(path, 'التاريخ', holds: 'entryDate', isRequired: true, showInReports: true);
    final amount = api.addColumn(path, 'المبلغ', holds: 'entryAmount', isRequired: true, showInReports: true);
    final description = api.addColumn(path, 'الوصف', holds: 'description');
    final account = api.addColumn(path, 'الحساب', holds: 'account', isRequired: true);
    final area = api.addColumn(path, 'المساحة م²', holds: 'number', isRequired: true, showInReports: true);
    final side = api.addColumn(path, 'الجهة', holds: 'list', listId: list['id']! as String, choices: list['choices']! as List<Map<String, Object>>);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.columnSetsKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.rowKey('columnSets', set).body)));
    return (
      api: api,
      path: path,
      date: date['id']! as String,
      amount: amount['id']! as String,
      description: description['id']! as String,
      account: account['id']! as String,
      area: area['id']! as String,
      list: side['id']! as String,
    );
  }

  /// The id the API gave the column named [name] at [path].
  String columnNamed(FakeApi api, String path, String name) => api.columns[path]!.singleWhere((column) => column['name'] == name)['id']! as String;

  /// Chooses [value] as what the column holds, in the Add column dialog.
  Future<void> hold(WidgetTester tester, FakeApi api, String value) async {
    await act(tester, api, () => tester.tap(find.byKey(SetColumnsScreen.holdsKey)));
    await act(tester, api, () => tester.tap(find.byKey(SetColumnsScreen.holdsOptionKey(value).label).hitTestable()));
  }

  Future<void> edit(WidgetTester tester, FakeApi api, String id) => chooseFromMenu(tester, api, SetColumnsScreen.menuKey(id), SetColumnsScreen.editKey);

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

  testWidgets('a row says what the column holds, its list by name, whether entry requires it and whether it prints', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, SetColumnsScreen.detailsKey(opened.date)), 'en columns.typeEntryDate · en columns.required · en columns.inReports');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.description)), 'en columns.typeDescription · en columns.optional');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.area)), 'en columns.typeNumber · en columns.required · en columns.inReports');
    expect(text(tester, SetColumnsScreen.detailsKey(opened.list)), 'en columns.typeList: الجهة · en columns.optional');
  });

  testWidgets('AC-41.2, redix-api #193 R7: the date and the amount are marked fixed and do not swipe; every other column swipes', (tester) async {
    final opened = await openColumns(tester);

    for (final fixed in [opened.date, opened.amount]) {
      expect(text(tester, SetColumnsScreen.chipKey(fixed)), 'en columns.fixed');
      expect(find.byKey(SetColumnsScreen.rowKey(fixed).bar), findsNothing);
      expect(find.byKey(SetColumnsScreen.menuKey(fixed)), findsOneWidget, reason: 'its name changes');
    }
    for (final other in [opened.description, opened.account, opened.area, opened.list]) {
      expect(find.byKey(SetColumnsScreen.chipKey(other)), findsNothing);
      expect(find.byKey(SetColumnsScreen.rowKey(other).bar), findsOneWidget);
    }
  });

  testWidgets('AC-41.1: a column is added to the set with what was chosen', (tester) async {
    final opened = await openColumns(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.addKey)));
    await tester.enterText(find.byKey(SetColumnsScreen.columnNameKey), 'رقم أمر الشراء');
    await hold(tester, opened.api, 'number');
    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.requiredKey)));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, opened.path);
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'رقم أمر الشراء', 'holds': 'number', 'isRequired': true, 'showInReports': true});
    expect(text(tester, SetColumnsScreen.nameKey(columnNamed(opened.api, opened.path, 'رقم أمر الشراء'))), 'رقم أمر الشراء');
  });

  testWidgets('redix-api #193 R3, R14: a column offers one of the project\'s lists by its name', (tester) async {
    final opened = await openColumns(tester);
    final list = opened.api.lists['project-0']!.single['id']! as String;

    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.addKey)));
    await tester.enterText(find.byKey(SetColumnsScreen.columnNameKey), 'جهة التسليم');
    await hold(tester, opened.api, list);
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    final sent = opened.api.sentStructureChanges.single.$2;
    expect((sent['holds'], sent['listId']), ('list', list));
    expect(text(tester, SetColumnsScreen.detailsKey(columnNamed(opened.api, opened.path, 'جهة التسليم'))), startsWith('en columns.typeList: الجهة'));
  });

  testWidgets('redix-api #193 R8: what a set holds once already is gray in the choice, a value never is, and the date and the amount are not offered', (tester) async {
    final opened = await openColumns(tester);
    bool isOffered(String value) => tester.widgetList<DropdownMenuItem<String>>(find.byKey(SetColumnsScreen.holdsOptionKey(value), skipOffstage: false)).first.enabled;

    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.addKey)));
    expect(text(tester, SetColumnsScreen.holdsTakenKey), 'en columns.holdsTaken');
    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.holdsKey)));

    expect((isOffered('description'), isOffered('account')), (false, false));
    expect((isOffered('supplier'), isOffered('paymentMethod'), isOffered('agreement'), isOffered('file')), (true, true, true, true));
    expect((isOffered('text'), isOffered('number'), isOffered('money'), isOffered('date')), (true, true, true, true));
    for (final never in ['entryDate', 'entryAmount', 'list']) {
      expect(find.byKey(SetColumnsScreen.holdsOptionKey(never), skipOffstage: false), findsNothing, reason: never);
    }
    for (final group in ['columns.holdsValues', 'columns.holdsLists', 'columns.holdsEntry']) {
      expect(find.byKey(SetColumnsScreen.holdsGroupKey(group).label, skipOffstage: false), findsAtLeast(1), reason: group);
    }
  });

  testWidgets("redix-api #107 R2: a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
    final opened = await openColumns(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.addKey)));
    await tester.enterText(find.byKey(SetColumnsScreen.columnNameKey), ' ');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ChangeDialog.messageKey), 'en columns.invalidName');
    expect(opened.api.sentStructureChanges, isEmpty);
  });

  testWidgets('a refused column stays in its dialog with why', (tester) async {
    final opened = await openColumns(tester);
    opened.api.structureAnswer = (status: 409, code: 'columnNameTaken');

    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.addKey)));
    await tester.enterText(find.byKey(SetColumnsScreen.columnNameKey), 'الوصف');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ChangeDialog.messageKey), 'en columns.columnNameTaken');
  });

  testWidgets('redix-api #193 R7: the date and the amount change their name only, and their dialog says they stay', (tester) async {
    final opened = await openColumns(tester);

    await edit(tester, opened.api, opened.date);
    expect(text(tester, SetColumnsScreen.fixedColumnKey), 'en columns.fixedColumn');
    expect(tester.widget<SwitchListTile>(find.byKey(SetColumnsScreen.requiredKey)).onChanged, isNull);
    expect(tester.widget<SwitchListTile>(find.byKey(SetColumnsScreen.showInReportsKey)).onChanged, isNull);
    await tester.enterText(find.byKey(SetColumnsScreen.columnNameKey), 'تاريخ الفاتورة');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(opened.api.sentStructureChanges.single.$1, 'PUT ${opened.path}/${opened.date}');
    expect(opened.api.sentStructureChanges.single.$2, {'name': 'تاريخ الفاتورة', 'isRequired': true, 'showInReports': true});
    expect(text(tester, SetColumnsScreen.nameKey(opened.date)), 'تاريخ الفاتورة');
  });

  testWidgets('another column changes what entry asks and what prints; its dialog offers nothing else to hold', (tester) async {
    final opened = await openColumns(tester);

    await edit(tester, opened.api, opened.description);
    expect(find.byKey(SetColumnsScreen.holdsKey), findsNothing);
    expect(find.byKey(SetColumnsScreen.fixedColumnKey), findsNothing);
    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.requiredKey)));
    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.showInReportsKey)));
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, SetColumnsScreen.detailsKey(opened.description)), 'en columns.typeDescription · en columns.required · en columns.inReports');
  });

  testWidgets('redix-api #129: a list\'s dialog names its choices, each with its sign', (tester) async {
    final opened = await openColumns(tester);

    await edit(tester, opened.api, opened.list);

    expect(text(tester, SetColumnsScreen.choicesKey), 'en columns.choices: شرق · مرتجع (en lists.minus)');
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

  testWidgets('redix-api #193 R7, G1: a fact\'s column says its entries keep it, and the account\'s that new entries move no money', (tester) async {
    final opened = await openColumns(tester);
    opened.api.columnUse[opened.description] = (tables: 1, entries: 4);
    opened.api.columnUse[opened.account] = (tables: 1, entries: 7);

    await swipeToAsk(tester, opened.api, SetColumnsScreen.rowKey(opened.description));
    expect(text(tester, SetColumnsScreen.rowKey(opened.description).question.label), 'en columns.removeFact الوصف 4');
    await act(tester, opened.api, () => tester.tap(find.byKey(SetColumnsScreen.rowKey(opened.description).cancel)));

    await swipeToAsk(tester, opened.api, SetColumnsScreen.rowKey(opened.account));
    expect(text(tester, SetColumnsScreen.rowKey(opened.account).question.label), 'en columns.removeFact الحساب 7\nen columns.removeAccount');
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
    expect((opened.api.sentStructureChanges.single.$2['ids'] as List<dynamic>).first, opened.amount);
    expect(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.amount))).dy, lessThan(tester.getTopLeft(find.byKey(SetColumnsScreen.rowKey(opened.date))).dy));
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
    expect(isEnabled(tester, SetColumnsScreen.addKey), isFalse);
    expect(find.byKey(SetColumnsScreen.hintKey), findsNothing);
    expect(find.byKey(SetColumnsScreen.handleKey(opened.date)), findsNothing);
    expect(find.byKey(SetColumnsScreen.menuKey(opened.area)), findsNothing);
    expect(find.byKey(SetColumnsScreen.rowKey(opened.area).bar), findsNothing);
  });

  testWidgets('redix-api #193 R8: what each column holds has a word of its own', (tester) async {
    expect({for (final holds in ColumnHolds.values) holds.wordKey}, hasLength(ColumnHolds.values.length));
  });
}

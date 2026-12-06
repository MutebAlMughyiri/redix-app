// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

/// UC-013, redix-api #196 R2, R7, D3: Columns, the project's columns in one order, read only (redix-app #126).
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<void> tap(WidgetTester tester, FakeApi api, Key key) => act(tester, api, () => tester.tap(find.byKey(key)));

  /// A project whose columns are the fixed ones and the usual facts, then an area and a list of sides, the item الحفر's table ticking the area; opened on Columns.
  Future<({FakeApi api, Map<String, String> ids})> openColumns(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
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
    return (api: api, ids: {for (final column in api.projectColumnsOf('project-0')) column['name']! as String: column['id']! as String});
  }

  testWidgets('redix-api #196 R2, D3: Columns opens on the project\'s columns in their one order, under its name', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, ScreenTitle.titleKey), 'en columns.title');
    expect(text(tester, ScreenTitle.subjectKey), 'مشروع A');
    final tops = [for (final name in ['التاريخ', 'الوصف', 'المساحة', 'الجهة']) tester.getTopLeft(find.byKey(ColumnsScreen.rowKey(opened.ids[name]!))).dy];
    expect(tops, orderedEquals([...tops]..sort()));
  });

  testWidgets('UC-013: a row says what the column holds, a list with its choices, whether reports print it and how many tables tick it', (tester) async {
    final opened = await openColumns(tester);

    expect(text(tester, ColumnsScreen.detailsKey(opened.ids['المساحة']!)), 'en columns.typeNumber · en columns.inReports · en reports.tablesCount 1');
    expect(text(tester, ColumnsScreen.detailsKey(opened.ids['الجهة']!)), 'en columns.typeList: شرق · غرب · en reports.tablesCount 0');
  });

  testWidgets('redix-api #196 R7: the five fixed columns are marked fixed; any other column has no mark', (tester) async {
    final opened = await openColumns(tester);

    for (final fixed in ['التاريخ', 'الوصف', 'نوع الحركة', 'الحساب', 'المبلغ']) {
      expect(text(tester, ColumnsScreen.fixedKey(opened.ids[fixed]!)), 'en columns.fixed', reason: fixed);
    }
    for (final other in ['المورد', 'المساحة', 'الجهة']) {
      expect(find.byKey(ColumnsScreen.fixedKey(opened.ids[other]!)), findsNothing, reason: other);
    }
  });

  testWidgets('a list that cannot be read offers to try again', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    api.online = false;

    await scrollAndTap(tester, api, HomeScreen.columnsKey('project-0'));

    expect(text(tester, ApiListBody.messageKey), 'en columns.loadFailed');
  });

  testWidgets('redix-app #126 R1, R2: Columns change nothing, for whoever shapes the structure too: no New column, no handle, no swipe, and a tap opens nothing', (tester) async {
    final opened = await openColumns(tester);

    expectNothingToChange();
    await tap(tester, opened.api, ColumnsScreen.rowKey(opened.ids['المساحة']!));
    expect(find.byType(Dialog), findsNothing);
    expect(opened.api.sentStructureChanges, isEmpty);
  });
}

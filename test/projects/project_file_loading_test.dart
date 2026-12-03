// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_file_loading.dart';
import 'package:redix/projects/project_file_refusals_screen.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// UC-071, redix-api #132, #193: a project's file is imported from «استيراد ملف»: what it would add is asked about first, and then it is brought in. Every file here is made up
/// for the test.
void main() {
  const project = 'project-0';
  final importFile = HomeScreen.importFileKey(project);
  const previewed = ('/projects/$project/project-file?preview=true', 'مشروع الاختبار.json');
  const imported = ('/projects/$project/project-file', 'مشروع الاختبار.json');
  final madeUpFile = PickedFile('مشروع الاختبار.json', '/phone/project.json', Uint8List.fromList(utf8.encode('{"format": "redix.project", "version": 1}')));

  /// The home of a project seen with [permissions], its file to load picked from the phone's files.
  Future<(FakeApi, FakeCapture)> onTheHome(WidgetTester tester, {List<String> permissions = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    final capture = FakeCapture()..files = madeUpFile;
    await openProject(tester, api, capture: capture);
    await showProjectSetting(tester, importFile);
    await bringIntoView(tester, find.byKey(importFile));
    return (api, capture);
  }

  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  testWidgets('AC-57.2, UC-073 D2, D10: without «ملفات المشروع» «استيراد ملف» is not there, whatever else one holds', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: [for (final permission in managerAndFinance) if (permission != 'manageProjectFiles') permission]);
    await openProject(tester, api);
    await showProjectSetting(tester, importFile);
    expect(find.byKey(importFile), findsNothing);
  });

  testWidgets('AC-57.2, UC-073 D2: «ملفات المشروع» opens «استيراد ملف» without «إدارة المشروع»', (tester) async {
    await onTheHome(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'manageProject') permission]);
    expect(isEnabled(tester, importFile), isTrue);
    expect(text(tester, importFile.label), 'en projects.importFile');
  });

  testWidgets('redix-api #193 R13: a project that holds entries imports too', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.addEntry();
    await openProject(tester, api);
    await showProjectSetting(tester, importFile);

    expect(isEnabled(tester, importFile), isTrue);
  });

  testWidgets('FR-57, redix-api #193 G7: the file is previewed, and the question names it with what it adds; going back imports nothing', (tester) async {
    final (api, _) = await onTheHome(tester);

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(text(tester, ConfirmDialog.titleKey), 'en projects.importFile');
    expect(text(tester, ConfirmDialog.subjectKey), 'مشروع الاختبار.json');
    expect(
      text(tester, ConfirmDialog.explanationKey),
      'en projects.importAdds مشروع A en projects.importPart.items 4 · en projects.importPart.columnSets 2 · en projects.loadFileDone 8 6 7\nen projects.loadFileWhat',
    );
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.cancelKey)));
    expect(api.sentProjectFiles, [previewed]);
  });

  testWidgets('FR-57, AC-57.1: once imported the bar says what the API brought in, and the button stays', (tester) async {
    final (api, _) = await onTheHome(tester);

    await act(tester, api, () => tester.tap(find.byKey(importFile)));
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

    expect(api.sentProjectFiles, [previewed, imported]);
    expect(text(tester, importedKey.label), 'en projects.importAdds مشروع A en projects.importPart.items 4 · en projects.importPart.columnSets 2 · en projects.loadFileDone 8 6 7');
    await showProjectSetting(tester, importFile);
    expect(isEnabled(tester, importFile), isTrue);
  });

  testWidgets('redix-api #193 G7: a file whose tables the project has already says so', (tester) async {
    final (api, _) = await onTheHome(tester);
    api.projectFileAnswer = (status: 200, body: {'adds': <Object>[], 'entries': 0, 'tables': 0, 'report': 0});

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(text(tester, ConfirmDialog.explanationKey), 'en projects.importNothing\nen projects.loadFileWhat');
  });

  testWidgets('a file refused only as it is imported says why, and nothing is said to be in', (tester) async {
    final (api, _) = await onTheHome(tester);

    await act(tester, api, () => tester.tap(find.byKey(importFile)));
    api.projectFileAnswer = (status: 409, body: {'code': 'projectFinished'});
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

    expect(text(tester, messageKeyOf('projects.loadFile.projectFinished').label), 'en projects.loadFile.projectFinished');
    expect(find.byKey(importedKey), findsNothing);
  });

  testWidgets('AC-57.5, D14: every refused row opens a list of its own, by its item, table and row, each with its owner\'s word; nothing is asked or imported, and the button stays', (tester) async {
    final (api, _) = await onTheHome(tester);
    api.projectFileAnswer = (status: 400, body: {
      'code': 'rowsRefused',
      'rows': [
        {'category': 'التشطيب', 'item': 'بلاط', 'table': 'بلاط', 'row': 3, 'owner': 'file', 'code': 'accountNotInProject', 'value': 'حساب غير موجود', 'column': 'الحساب'},
        {'category': 'التشطيب', 'item': 'بلاط', 'table': 'بلاط', 'row': 41, 'owner': 'entry', 'code': 'invalidAmount', 'value': '', 'column': ''},
        {'category': 'رأس المال', 'item': 'رأس مال آخر', 'table': '', 'row': 0, 'owner': 'file', 'code': 'unknownChoice', 'value': 'إضافة', 'column': 'نوع الحركة'},
      ],
    });

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(api.sentProjectFiles, [previewed]);
    expect(text(tester, ProjectFileRefusalsScreen.headingKey), 'en projects.loadFile.rowsRefused');
    expect([for (var index = 0; index < 3; index++) text(tester, ProjectFileRefusalsScreen.refusalKey(index).title)], ['التشطيب · بلاط · بلاط · #3', 'التشطيب · بلاط · بلاط · #41', 'رأس المال · رأس مال آخر']);
    expect([for (var index = 0; index < 3; index++) text(tester, ProjectFileRefusalsScreen.refusalKey(index).subtitle)], [
      'en projects.loadFile.accountNotInProject حساب غير موجود',
      'en expenses.invalidAmount',
      'en projects.loadFile.unknownChoice إضافة نوع الحركة',
    ]);
    await pressBack(tester, api);
    await showProjectSetting(tester, importFile);
    expect(isEnabled(tester, importFile), isTrue);
  });

  testWidgets('D9: a file that carries entries and no report is imported with a bar that names no report', (tester) async {
    final (api, _) = await onTheHome(tester);
    api.projectFileAnswer = (status: 200, body: {'adds': <Object>[], 'entries': 3, 'tables': 2, 'report': 0});

    await act(tester, api, () => tester.tap(find.byKey(importFile)));
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

    expect(text(tester, importedKey.label), 'en projects.importNothing · en projects.loadFileDoneNoReport 3 2');
  });

  testWidgets('AC-29.3: a report the project issued already is listed with its number, and nothing is imported', (tester) async {
    final (api, _) = await onTheHome(tester);
    api.projectFileAnswer = (status: 400, body: {
      'code': 'rowsRefused',
      'rows': [
        {'category': '', 'item': '', 'table': '', 'row': 0, 'owner': 'file', 'code': 'reportAlreadyIssued', 'value': '7', 'column': ''},
      ],
    });

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(text(tester, ProjectFileRefusalsScreen.refusalKey(0).subtitle), 'en projects.loadFile.reportAlreadyIssued 7');
  });

  testWidgets('AC-57.9: a file that is not a project file says so in the bar, and opens no list', (tester) async {
    final (api, _) = await onTheHome(tester);
    api.projectFileAnswer = (status: 400, body: {'code': 'notAProjectFile'});

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(text(tester, messageKeyOf('projects.loadFile.notAProjectFile').label), 'en projects.loadFile.notAProjectFile');
    expect(find.byKey(ProjectFileRefusalsScreen.headingKey), findsNothing);
  });

  testWidgets('a person who picks nothing is asked nothing and sends nothing', (tester) async {
    final (api, capture) = await onTheHome(tester);
    capture.files = PickedFile.none();

    await act(tester, api, () => tester.tap(find.byKey(importFile)));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(api.sentProjectFiles, isEmpty);
  });
}

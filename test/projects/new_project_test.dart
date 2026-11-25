// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/projects/new_project_screen.dart';
import 'package:redix/projects/projects_screen.dart';

import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  Future<void> openForm(WidgetTester tester, FakeApi api) async {
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.newProjectKey)));
  }

  Future<void> addUnit(WidgetTester tester, FakeApi api, String name) => act(tester, api, () async {
    await tester.enterText(find.byKey(NewProjectScreen.unitNameKey), name);
    await tester.pump();
    await tester.tap(find.byKey(NewProjectScreen.addUnitKey));
  });

  Future<void> submit(WidgetTester tester, FakeApi api) => act(tester, api, () async {
    await tester.ensureVisible(find.byKey(NewProjectScreen.submitKey));
    await tester.tap(find.byKey(NewProjectScreen.submitKey));
  });

  String startDateShown(WidgetTester tester) => tester.widget<Text>(find.byKey(NewProjectScreen.startDateKey.label)).data!;

  testWidgets('a project is created with its units, at once, and the list shows it', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await addUnit(tester, api, 'الفلة الشرقية');
    await addUnit(tester, api, 'الفلة الشمالية');
    await submit(tester, api);

    final (path, body) = api.sentProjectChanges.single;
    expect(path, '/projects');
    expect(body['name'], 'مشروع B');
    expect(body['units'], ['الفلة الشرقية', 'الفلة الشمالية']);
    expect(body['partners'], isEmpty);
    expect(find.byKey(NewProjectScreen.submitKey), findsNothing);
    expect(tester.widget<Text>(find.byKey(ProjectsScreen.nameKey('project-0'))).data, 'مشروع B');
    expect(tester.widget<Text>(find.byKey(ProjectsScreen.detailsKey('project-0'))).data, 'الفلة الشرقية · الفلة الشمالية');
  });

  testWidgets('redix-api #109 (the owner, 8 Nov 2026: "we can declare the partners once create the project"): the partners declared, the one still typed last, go with the project, and a swipe takes one off', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    for (final partner in ['A', 'B']) {
      await act(tester, api, () async {
        await tester.enterText(find.byKey(NewProjectScreen.partnerNameKey), partner);
        await tester.pump();
        await tester.ensureVisible(find.byKey(NewProjectScreen.addPartnerKey));
        await tester.tap(find.byKey(NewProjectScreen.addPartnerKey));
      });
    }
    expect(tester.widget<Text>(find.byKey(NewProjectScreen.partnerKey(1).title)).data, 'B');
    await swipeToRemove(tester, api, NewProjectScreen.partnerKey(1));
    await tester.enterText(find.byKey(NewProjectScreen.partnerNameKey), 'ريم');
    await submit(tester, api);

    final (_, body) = api.sentProjectChanges.single;
    expect(body['units'], isEmpty);
    expect(body['partners'], ['A', 'ريم']);
  });

  testWidgets('a unit typed but not yet added goes with the project', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await addUnit(tester, api, 'الفلة الشرقية');
    await tester.enterText(find.byKey(NewProjectScreen.unitNameKey), 'الفلة الشمالية');
    await submit(tester, api);

    expect(api.sentProjectChanges.single.$2['units'], ['الفلة الشرقية', 'الفلة الشمالية']);
  });

  testWidgets('R5: the description written under the name goes with the project', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await tester.enterText(find.byKey(NewProjectScreen.descriptionKey), 'ثلاث فلل في حي الياسمين.');
    await submit(tester, api);

    expect(api.sentProjectChanges.single.$2['description'], 'ثلاث فلل في حي الياسمين.');
    expect(api.projects.single['description'], 'ثلاث فلل في حي الياسمين.');
  });

  testWidgets('R5: a project needs no description, and sends it empty', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await submit(tester, api);

    expect(api.sentProjectChanges.single.$2['description'], '');
  });

  testWidgets('R10: the description takes at most 2,000 characters, and a refused one says why and stays', (tester) async {
    config.apply({'projectDescriptionMaxLength': '2000'});
    addTearDown(() => config.apply({}));
    final api = FakeApi();
    await openForm(tester, api);
    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع A');
    await tester.enterText(find.byKey(NewProjectScreen.descriptionKey), 'و' * 2001);
    expect(tester.widget<TextField>(find.byKey(NewProjectScreen.descriptionKey)).controller!.text.length, 2000);

    api.projectAnswer = (status: 400, code: 'invalidDescription');
    await submit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewProjectScreen.messageKey)).data, 'en projects.invalidDescription');
    expect(tester.widget<TextField>(find.byKey(NewProjectScreen.descriptionKey)).controller!.text.length, 2000);
  });

  testWidgets("UC-006, redix-api #107 R2: two units of one name are refused on the form with the API's word, and nothing is sent", (tester) async {
    final api = FakeApi();
    await openForm(tester, api);
    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع A');
    await addUnit(tester, api, 'الفلة الشرقية');
    await addUnit(tester, api, 'الفلة الشرقية');

    await submit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewProjectScreen.messageKey)).data, 'en projects.unitNameTaken');
    expect(api.sentProjectChanges, isEmpty);
  });

  testWidgets('a project needs no units', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await submit(tester, api);

    expect(api.sentProjectChanges.single.$2['units'], isEmpty);
    expect(tester.widget<Text>(find.byKey(ProjectsScreen.detailsKey('project-0'))).data, 'en projects.noUnits');
  });

  testWidgets('redix-api #102: a unit is swiped off the list until the project is created, and the next one keeps its place', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await addUnit(tester, api, 'الفلة الشرقية');
    await addUnit(tester, api, 'الفلة الشمالية');
    expect(find.byKey(NewProjectScreen.unitKey(0).bar), findsOneWidget);
    await swipeToRemove(tester, api, NewProjectScreen.unitKey(0));

    expect(find.byKey(NewProjectScreen.unitKey(0)), findsNothing);
    expect(tester.widget<Text>(find.byKey(NewProjectScreen.unitKey(1).title)).data, 'الفلة الشمالية');
    await submit(tester, api);
    expect(api.sentProjectChanges.single.$2['units'], ['الفلة الشمالية']);
  });

  testWidgets('Add unit waits for a name', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);

    TextButton addUnitButton() => tester.widget<TextButton>(find.byKey(NewProjectScreen.addUnitKey));

    expect(addUnitButton().onPressed, isNull);

    await tester.enterText(find.byKey(NewProjectScreen.unitNameKey), '   ');
    await tester.pump();
    expect(addUnitButton().onPressed, isNull);

    await tester.enterText(find.byKey(NewProjectScreen.unitNameKey), 'الفلة الشرقية');
    await tester.pump();
    expect(addUnitButton().onPressed, isNotNull);
  });

  testWidgets('a refused name shows its own line, and nothing typed is lost', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);
    await addUnit(tester, api, 'الفلة الشرقية');

    api.projectAnswer = (status: 400, code: 'invalidName');
    await submit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewProjectScreen.messageKey)).data, 'en projects.invalidName');
    expect(find.byKey(NewProjectScreen.unitKey(0)), findsOneWidget);
  });

  testWidgets('a unit name the project already has is refused with its own word (BR-37)', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);
    await addUnit(tester, api, 'الفلة الشرقية');
    await tester.enterText(find.byKey(NewProjectScreen.unitNameKey), 'الفلة الشرقية');

    api.projectAnswer = (status: 400, code: 'unitNameTaken');
    await submit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewProjectScreen.messageKey)).data, 'en projects.unitNameTaken');
    expect(find.byKey(NewProjectScreen.unitKey(0)), findsOneWidget);
  });

  testWidgets('without a network the form says so, and nothing typed is lost', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);
    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');

    api.online = false;
    await submit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewProjectScreen.messageKey)).data, 'en projects.noConnection');
    expect(tester.widget<TextField>(find.byKey(NewProjectScreen.nameKey)).controller!.text, 'مشروع B');
  });

  testWidgets('the start date is today until changed, sent as a date and shown as dd.MM.yyyy', (tester) async {
    final api = FakeApi();
    await openForm(tester, api);
    final today = DateTime.now();

    expect(startDateShown(tester), formatDate(today));

    await act(tester, api, () => tester.tap(find.byKey(NewProjectScreen.startDateKey)));
    await act(tester, api, () async {
      await tester.tap(find.text('15'));
      await tester.pump();
      await tester.tap(find.text('OK'));
    });
    final picked = DateTime(today.year, today.month, 15);
    expect(startDateShown(tester), formatDate(picked));

    await tester.enterText(find.byKey(NewProjectScreen.nameKey), 'مشروع B');
    await submit(tester, api);
    expect(api.sentProjectChanges.single.$2['startDate'], picked.toIso8601String().substring(0, 10));
  });
}

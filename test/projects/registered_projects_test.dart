// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/projects/registered_projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';

import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import '../app_harness.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/reason_sheet.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<FakeApi> openList(WidgetTester tester) async {
    final api = FakeApi()
      ..permissions = admin
      ..addRegistered('مشروع C');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));
    return api;
  }

  testWidgets('a waiting project shows what is needed to decide', (tester) async {
    await openList(tester);

    expect(text(tester, RegisteredProjectsScreen.nameKey('registered-0')), 'مشروع C');
    expect(text(tester, RegisteredProjectsScreen.detailsKey('registered-0')), '05.11.2026 · الفلة الغربية');
    expect(text(tester, RegisteredProjectsScreen.managerKey('registered-0')), 'ريم · reem@example.com · 0500000000');
  });

  testWidgets('redix-api #190 D12: a manager who typed no name shows as their email, once', (tester) async {
    final api = FakeApi()
      ..permissions = admin
      ..addRegistered('مشروع C', managerName: 'reem@example.com');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));

    expect(text(tester, RegisteredProjectsScreen.managerKey('registered-0')), 'reem@example.com · 0500000000');
  });

  testWidgets('R11: the admin reads the description before deciding', (tester) async {
    final api = FakeApi()
      ..permissions = admin
      ..addRegistered('مشروع C', description: 'ثلاث فلل في حي الياسمين، التمويل من الشركاء.');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));

    expect(text(tester, RegisteredProjectsScreen.descriptionKey('registered-0')), 'ثلاث فلل في حي الياسمين، التمويل من الشركاء.');
  });

  testWidgets('R11: a project registered with no description shows no description line', (tester) async {
    await openList(tester);

    expect(find.byKey(RegisteredProjectsScreen.descriptionKey('registered-0')), findsNothing);
  });

  testWidgets('with nothing waiting, the list says so', (tester) async {
    final api = FakeApi()..permissions = admin;
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));

    expect(text(tester, ApiListBody.emptyKey), 'en registered.empty');
  });

  testWidgets('Approve sends it, and it leaves the list', (tester) async {
    final api = await openList(tester);

    await act(tester, api, () => tester.tap(find.byKey(RegisteredProjectsScreen.approveKey('registered-0'))));

    expect(api.sentRegistrations.single.$1, '/projects/registered-0/approve');
    expect(find.byKey(RegisteredProjectsScreen.cardKey('registered-0')), findsNothing);
  });

  testWidgets('a refused decision shows its word in a SnackBar', (tester) async {
    final api = await openList(tester);

    api.registrationAnswer = (status: 409, code: 'notPending');
    await act(tester, api, () => tester.tap(find.byKey(RegisteredProjectsScreen.approveKey('registered-0'))));

    expect(text(tester, messageKeyOf('registered.notPending').label), 'en registered.notPending');
  });

  testWidgets('Reject names the project, sends the reason, and it leaves the list', (tester) async {
    final api = await openList(tester);

    await act(tester, api, () => tester.tap(find.byKey(RegisteredProjectsScreen.rejectKey('registered-0'))));
    expect(text(tester, ReasonSheet.aboutKey), 'مشروع C');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(ReasonSheet.reasonKey), 'الاسم مكرر');
      await tester.tap(find.byKey(ReasonSheet.sendKey));
    });

    final (path, body) = api.sentRegistrations.single;
    expect(path, '/projects/registered-0/reject');
    expect(body, {'reason': 'الاسم مكرر'});
    expect(find.byKey(RegisteredProjectsScreen.cardKey('registered-0')), findsNothing);
  });

  testWidgets('a reason the API refuses stays in the dialog', (tester) async {
    final api = await openList(tester);
    await act(tester, api, () => tester.tap(find.byKey(RegisteredProjectsScreen.rejectKey('registered-0'))));

    api.registrationAnswer = (status: 400, code: 'invalidReason');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(ReasonSheet.reasonKey), 'الاسم مكرر');
      await tester.tap(find.byKey(ReasonSheet.sendKey));
    });

    expect(text(tester, ReasonSheet.messageKey), 'en registered.invalidReason');
  });

  testWidgets("AC-52.2, redix-api #107 R2: an empty reason is refused in the dialog with the API's word, and nothing is sent", (tester) async {
    final api = await openList(tester);
    await act(tester, api, () => tester.tap(find.byKey(RegisteredProjectsScreen.rejectKey('registered-0'))));

    await act(tester, api, () => tester.tap(find.byKey(ReasonSheet.sendKey)));

    expect(text(tester, ReasonSheet.messageKey), 'en registered.reasonRequired');
    expect(api.sentRegistrations, isEmpty);
  });

  testWidgets('without a network the list says so, and Try again reads it', (tester) async {
    final api = FakeApi()
      ..permissions = admin
      ..addRegistered('مشروع C');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));

    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));
    expect(text(tester, ApiListBody.messageKey), 'en registered.loadFailed');

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));
    expect(find.byKey(RegisteredProjectsScreen.cardKey('registered-0')), findsOneWidget);
  });
}

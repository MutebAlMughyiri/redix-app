// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/users/table_ticks.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/users/new_user_screen.dart';
import 'package:redix/users/users_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  Future<FakeApi> openForm(WidgetTester tester, {void Function(FakeApi api)? arrange}) async {
    final api = FakeApi()..addProject('مشروع A');
    arrange?.call(api);
    api.give(api.addUser('A', username: 'owner'), 'project-0', managerAndFinance);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.newUserKey)));
    return api;
  }

  Future<void> fillAndSubmit(WidgetTester tester, FakeApi api) => act(tester, api, () async {
    await tester.enterText(find.byKey(NewUserScreen.nameKey), 'B');
    await tester.enterText(find.byKey(NewUserScreen.usernameKey), 'b');
    await tester.enterText(find.byKey(NewUserScreen.mobileKey), '0500000000');
    await tester.enterText(find.byKey(NewUserScreen.emailKey), 'b@example.com');
    await tester.enterText(find.byKey(NewUserScreen.passwordKey), 'Temporary-1');
    await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
    await tester.tap(find.byKey(NewUserScreen.submitKey));
  });

  String typed(WidgetTester tester, Key key) => tester.widget<TextField>(find.byKey(key)).controller!.text;

  testWidgets('a user is added, and the list shows them', (tester) async {
    final api = await openForm(tester);

    await fillAndSubmit(tester, api);

    final (path, body) = api.sentUserChanges.single;
    expect(path, '/projects/project-0/users');
    expect(body, {'displayName': 'B', 'username': 'b', 'roleName': '', 'mobile': '0500000000', 'email': 'b@example.com', 'temporaryPassword': 'Temporary-1', 'permissions': ['readProject'], 'unseenTableIds': <String>[]});
    expect(find.byKey(NewUserScreen.submitKey), findsNothing);
    expect(tester.widget<Text>(find.byKey(UsersScreen.nameKey('user-1'))).data, 'B');
  });

  testWidgets('redix-api #127 AC-55.1: the form asks for the email, which is sent with the new person', (tester) async {
    final api = await openForm(tester);

    expect(tester.widget<TextField>(find.byKey(NewUserScreen.emailKey)).decoration!.labelText, 'en users.email');
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['email'], 'b@example.com');
  });

  testWidgets('redix-api #127 AC-55.1, R9: an email the API refuses keeps the form open saying why, with what was typed', (tester) async {
    final api = await openForm(tester);
    api.userAnswer = (status: 409, code: 'emailTaken');

    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.emailTaken');
    expect(typed(tester, NewUserScreen.emailKey), 'b@example.com');
    expect(find.byKey(NewUserScreen.submitKey), findsOneWidget);
  });

  testWidgets('the owner, 9 Nov 2026: a role name typed beside the username is sent with the new user, and the list shows it beside the username', (tester) async {
    final api = await openForm(tester);

    await tester.enterText(find.byKey(NewUserScreen.roleNameKey), 'مشرف ميداني');
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['roleName'], 'مشرف ميداني');
    expect(tester.widget<Text>(find.byKey(UsersScreen.detailsKey('user-1'))).data, 'b · مشرف ميداني · 0500000000');
  });

  testWidgets('what is ticked is sent with the new user, and See the project is always ticked', (tester) async {
    final api = await openForm(tester);
    Finder tick(Permission permission) => find.byKey(NewUserScreen.permissionKey(permission).body);

    expect(tester.widget<CheckboxListTile>(tick(Permission.readProject)).onChanged, isNull);
    await tester.ensureVisible(tick(Permission.recordEntries));
    await tester.tap(tick(Permission.recordEntries));
    await tester.pump();
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['permissions'], ['readProject', 'recordEntries']);
    expect(find.byKey(NewUserScreen.permissionKey(Permission.approveProjects)), findsNothing);
  });

  testWidgets('a tick taken off again is not sent', (tester) async {
    final api = await openForm(tester);
    final recordEntries = find.byKey(NewUserScreen.permissionKey(Permission.recordEntries).body);
    await tester.ensureVisible(recordEntries);
    await tester.tap(recordEntries);
    await tester.pump();
    await tester.tap(recordEntries);
    await tester.pump();
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['permissions'], ['readProject']);
  });

  group('redix-api #106, #184: the partners a new person sees, ticked among the tables', () {
    /// The form on a screen tall enough for every tick and both partners, whose send button then needs no scrolling (UC-073 added «ملفات المشروع»'s tick).
    Future<(FakeApi, String, String)> openWithPartners(WidgetTester tester) async {
      tester.view.physicalSize = const Size(2400, 9000);
      addTearDown(tester.view.reset);
      late String khaled;
      late String saad;
      final api = await openForm(tester, arrange: (api) {
        khaled = api.addPartner('project-0', 'خالد')['id']! as String;
        saad = api.addPartner('project-0', 'سعد')['id']! as String;
      });
      return (api, khaled, saad);
    }

    Future<void> tap(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    testWidgets('a partner unticked among the tables is sent unseen with the new person; one ticked again is not', (tester) async {
      final (api, khaled, saad) = await openWithPartners(tester);
      await tap(tester, TableTicks.categoryKey('category-capital'));
      await tap(tester, TableTicks.tableKey(khaled).body);
      await tap(tester, TableTicks.tableKey(saad).body);
      await tap(tester, TableTicks.tableKey(saad).body);

      expect(tester.widget<CheckboxListTile>(find.byKey(TableTicks.tableKey(khaled).body)).value, isFalse);
      await fillAndSubmit(tester, api);

      expect(api.sentUserChanges.single.$2['permissions'], ['readProject']);
      expect(api.sentUserChanges.single.$2['unseenTableIds'], [khaled]);
    });
  });

  testWidgets("redix-api #107 R2, R8: a role name longer than the API's roleNameMaxLength is refused on the form with the API's word, what was typed kept, and nothing is sent", (tester) async {
    config.apply({'roleNameMaxLength': '5'});
    addTearDown(() => config.apply({}));
    final api = await openForm(tester);

    await tester.enterText(find.byKey(NewUserScreen.roleNameKey), 'مشرف ميداني');
    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.invalidRoleName');
    expect(typed(tester, NewUserScreen.roleNameKey), 'مشرف ميداني');
    expect(api.sentUserChanges, isEmpty);
  });

  testWidgets("redix-api #107 R2: a temporary password that is the username is refused on the form with the API's word, and nothing is sent", (tester) async {
    final api = await openForm(tester);

    await act(tester, api, () async {
      await tester.enterText(find.byKey(NewUserScreen.nameKey), 'B');
      await tester.enterText(find.byKey(NewUserScreen.usernameKey), 'Builder-1');
      await tester.enterText(find.byKey(NewUserScreen.emailKey), 'b@example.com');
      await tester.enterText(find.byKey(NewUserScreen.passwordKey), 'builder-1');
      await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
      await tester.tap(find.byKey(NewUserScreen.submitKey));
    });

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.weakPassword');
    expect(api.sentUserChanges, isEmpty);
  });

  testWidgets('a mobile typed in Arabic digits is sent in Western digits', (tester) async {
    final api = await openForm(tester);

    await act(tester, api, () async {
      await tester.enterText(find.byKey(NewUserScreen.nameKey), 'B');
      await tester.enterText(find.byKey(NewUserScreen.usernameKey), 'b');
      await tester.enterText(find.byKey(NewUserScreen.mobileKey), '٠٥٠٠٠٠٠٠٠٠');
      await tester.enterText(find.byKey(NewUserScreen.emailKey), 'b@example.com');
      await tester.enterText(find.byKey(NewUserScreen.passwordKey), 'Temporary-1');
      await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
      await tester.tap(find.byKey(NewUserScreen.submitKey));
    });

    expect(api.sentUserChanges.single.$2['mobile'], '0500000000');
  });

  testWidgets('the temporary password shows as typed, so the project manager can pass it on', (tester) async {
    await openForm(tester);

    expect(tester.widget<TextField>(find.byKey(NewUserScreen.passwordKey)).obscureText, isFalse);
  });

  testWidgets('redix-api #113: the temporary password says it changes at first sign-in, and what the password policy asks', (tester) async {
    await openForm(tester);

    expect(tester.widget<TextField>(find.byKey(NewUserScreen.passwordKey)).decoration!.helperText, 'en users.temporaryPasswordHint · en common.passwordRules');
  });

  testWidgets('redix-app #98: refused from the bottom of a long form on a small screen, its line above the first field is built and brought into view', (tester) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = await openForm(tester);

    api.userAnswer = (status: 409, code: 'usernameTaken');
    await fillAndSubmit(tester, api);

    expectErrorAbove(tester, NewUserScreen.messageKey, NewUserScreen.nameKey);
  });

  testWidgets('a taken username shows its own line, and nothing typed is lost', (tester) async {
    final api = await openForm(tester);

    api.userAnswer = (status: 409, code: 'usernameTaken');
    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.usernameTaken');
    expectErrorAbove(tester, NewUserScreen.messageKey, NewUserScreen.nameKey);
    expect(typed(tester, NewUserScreen.nameKey), 'B');
    expect(typed(tester, NewUserScreen.usernameKey), 'b');
    expect(typed(tester, NewUserScreen.passwordKey), 'Temporary-1');
  });

  testWidgets('without a network the form says so, and nothing typed is lost', (tester) async {
    final api = await openForm(tester);

    api.online = false;
    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.noConnection');
    expect(typed(tester, NewUserScreen.usernameKey), 'b');
  });
}

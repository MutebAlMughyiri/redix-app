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

/// What the form ticks for every new person and sends, «قراءة المشروع» aside, which joining gives (redix-api #208 R5, D20).
void main() {
  Future<FakeApi> openForm(WidgetTester tester, {void Function(FakeApi api)? arrange}) async {
    final api = FakeApi()..addProject('مشروع A');
    arrange?.call(api);
    api.give(api.addUser('A', email: 'owner@example.com'), 'project-0', managerAndFinance);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.newUserKey)));
    return api;
  }

  Future<void> fillAndSubmit(WidgetTester tester, FakeApi api) => act(tester, api, () async {
    await tester.enterText(find.byKey(NewUserScreen.nameKey), 'B');
    await tester.enterText(find.byKey(NewUserScreen.mobileKey), '0500000000');
    await tester.enterText(find.byKey(NewUserScreen.emailKey), 'b@example.com');
    await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
    await tester.tap(find.byKey(NewUserScreen.submitKey));
  });

  String typed(WidgetTester tester, Key key) => tester.widget<TextField>(find.byKey(key)).controller!.text;

  testWidgets('a user is added, and the list shows them', (tester) async {
    final api = await openForm(tester);

    await fillAndSubmit(tester, api);

    final (path, body) = api.sentUserChanges.single;
    expect(path, '/projects/project-0/users');
    expect(body, {'email': 'b@example.com', 'displayName': 'B', 'roleName': '', 'mobile': '0500000000', 'permissions': everyMember, 'unseenTableIds': <String>[]});
    expect(find.byKey(NewUserScreen.submitKey), findsNothing);
    expect(tester.widget<Text>(find.byKey(UsersScreen.nameKey('user-1'))).data, 'B');
  });

  testWidgets('redix-api #127 AC-55.1: the form asks for the email, which is sent with the new person', (tester) async {
    final api = await openForm(tester);

    expect(tester.widget<TextField>(find.byKey(NewUserScreen.emailKey)).decoration!.labelText, 'en users.email');
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['email'], 'b@example.com');
  });

  testWidgets('redix-api #190 D11, D12: an email is all a new person needs; with none, or one that cannot be an address, the form says so and nothing is sent', (tester) async {
    final api = await openForm(tester);
    Future<void> submit(String email) => act(tester, api, () async {
      await tester.enterText(find.byKey(NewUserScreen.emailKey), email);
      await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
      await tester.tap(find.byKey(NewUserScreen.submitKey));
    });
    expect(tester.widget<TextField>(find.byKey(NewUserScreen.nameKey)).decoration!.helperText, 'en users.nameHint');

    for (final (email, said) in [(' ', 'en users.emailRequired'), ('b at example', 'en users.emailInvalid')]) {
      await submit(email);
      expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, said);
    }
    expect(api.sentUserChanges, isEmpty);

    await submit('b@example.com');
    expect(api.sentUserChanges.single.$2, {'email': 'b@example.com', 'displayName': '', 'roleName': '', 'mobile': '', 'permissions': everyMember, 'unseenTableIds': <String>[]});
  });

  testWidgets('redix-api #127 AC-55.1, R9: an email the API refuses keeps the form open saying why, with what was typed', (tester) async {
    final api = await openForm(tester);
    api.userAnswer = (status: 409, code: 'emailTaken');

    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.emailTaken');
    expect(typed(tester, NewUserScreen.emailKey), 'b@example.com');
    expect(find.byKey(NewUserScreen.submitKey), findsOneWidget);
  });

  testWidgets('the owner, 9 Nov 2026: a role name typed is sent with the new user, and the list shows it beside the email', (tester) async {
    final api = await openForm(tester);

    await tester.enterText(find.byKey(NewUserScreen.roleNameKey), 'مشرف ميداني');
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['roleName'], 'مشرف ميداني');
    expect(tester.widget<Text>(find.byKey(UsersScreen.detailsKey('user-1'))).data, 'b@example.com · مشرف ميداني · 0500000000');
  });

  testWidgets('redix-api #208 R5: what is ticked is sent with the new user, the seven every member holds ticked from the start, and See the project always ticked', (tester) async {
    final api = await openForm(tester);
    Finder tick(Permission permission) => find.byKey(NewUserScreen.permissionKey(permission).body);

    expect(tester.widget<CheckboxListTile>(tick(Permission.readProject)).onChanged, isNull);
    await tester.ensureVisible(tick(Permission.recordEntries));
    await tester.tap(tick(Permission.recordEntries));
    await tester.pump();
    await fillAndSubmit(tester, api);

    expect(api.sentUserChanges.single.$2['permissions'], [...everyMember, 'recordEntries']);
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

    expect(api.sentUserChanges.single.$2['permissions'], everyMember);
  });

  group('redix-api #106, #184: the tables of رأس المال a new person sees', () {
    /// The form on a screen tall enough for every tick and both tables, whose send button then needs no scrolling (the ninety ticks of redix-api #208).
    Future<(FakeApi, String, String)> openWithCapital(WidgetTester tester) async {
      tester.view.physicalSize = const Size(2400, 30000);
      addTearDown(tester.view.reset);
      late List<String> tables;
      final api = await openForm(tester, arrange: (api) => tables = FakeApi.tableIdsOf(api.addCapital('project-0', ['خالد', 'سعد'])));
      return (api, tables[0], tables[1]);
    }

    Future<void> tap(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    testWidgets('redix-api #226 G2, findings row 659: رأس المال\'s tick is named by its word in the person\'s language', (tester) async {
      final (api, _, _) = await openWithCapital(tester);
      final capital = api.categories['project-0']!.expand((line) => line['items']! as List<Map<String, Object>>).singleWhere((item) => item['builtIn'] == 'capital')['id']! as String;

      expect(tester.widget<Text>(find.byKey(TableTicks.itemKey(capital).title)).data, 'en items.capital');
    });

    testWidgets('a table unticked is sent unseen with the new person; one ticked again is not', (tester) async {
      final (api, khaled, saad) = await openWithCapital(tester);
      await tap(tester, TableTicks.tableKey(khaled).body);
      await tap(tester, TableTicks.tableKey(saad).body);
      await tap(tester, TableTicks.tableKey(saad).body);

      expect(tester.widget<CheckboxListTile>(find.byKey(TableTicks.tableKey(khaled).body)).value, isFalse);
      await fillAndSubmit(tester, api);

      expect(api.sentUserChanges.single.$2['permissions'], everyMember);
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

  testWidgets('a mobile typed in Arabic digits is sent in Western digits', (tester) async {
    final api = await openForm(tester);

    await act(tester, api, () async {
      await tester.enterText(find.byKey(NewUserScreen.nameKey), 'B');
      await tester.enterText(find.byKey(NewUserScreen.mobileKey), '٠٥٠٠٠٠٠٠٠٠');
      await tester.enterText(find.byKey(NewUserScreen.emailKey), 'b@example.com');
      await tester.ensureVisible(find.byKey(NewUserScreen.submitKey));
      await tester.tap(find.byKey(NewUserScreen.submitKey));
    });

    expect(api.sentUserChanges.single.$2['mobile'], '0500000000');
  });

  testWidgets('redix-app #98: refused from the bottom of a long form on a small screen, its line above the first field is built and brought into view', (tester) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = await openForm(tester);

    api.userAnswer = (status: 409, code: 'alreadyInProject');
    await fillAndSubmit(tester, api);

    expectErrorAbove(tester, NewUserScreen.messageKey, NewUserScreen.emailKey);
  });

  testWidgets('redix-api #190 D11: someone already in the project shows its own line, and nothing typed is lost', (tester) async {
    final api = await openForm(tester);

    api.userAnswer = (status: 409, code: 'alreadyInProject');
    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.alreadyInProject');
    expectErrorAbove(tester, NewUserScreen.messageKey, NewUserScreen.emailKey);
    expect(typed(tester, NewUserScreen.nameKey), 'B');
    expect(typed(tester, NewUserScreen.emailKey), 'b@example.com');
  });

  testWidgets('without a network the form says so, and nothing typed is lost', (tester) async {
    final api = await openForm(tester);

    api.online = false;
    await fillAndSubmit(tester, api);

    expect(tester.widget<Text>(find.byKey(NewUserScreen.messageKey)).data, 'en users.noConnection');
    expect(typed(tester, NewUserScreen.emailKey), 'b@example.com');
  });
}

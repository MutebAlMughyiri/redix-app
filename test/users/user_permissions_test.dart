// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/auth/permission_group.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/users/permission_ticks.dart';
import 'package:redix/users/table_ticks.dart';
import 'package:redix/users/user_permissions_screen.dart';
import 'package:redix/users/users_screen.dart';
import 'package:redix/home/home_screen.dart';

import '../app_harness.dart';

void main() {
  /// B's Permissions, B holding [permissions], opened by someone holding [openerHolds], in a project whose رأس المال has the tables خالد and سعد.
  Future<FakeApi> openScreen(WidgetTester tester, {List<String> permissions = reader, List<String> openerHolds = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: openerHolds);
    api.addCapital('project-0', ['خالد', 'سعد']);
    final manager = api.addUser('A', email: 'owner@example.com');
    final user = api.addUser('B', email: 'b@example.com');
    api
      ..give(manager, 'project-0', managerAndFinance)
      ..give(user, 'project-0', permissions);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.menuKey('user-1'))));
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.permissionsKey)));
    return api;
  }

  Finder tick(Permission permission) => find.byKey(UserPermissionsScreen.permissionKey(permission).body);

  bool isTicked(WidgetTester tester, Permission permission) => tester.widget<CheckboxListTile>(tick(permission)).value!;

  Future<void> toggle(WidgetTester tester, FakeApi api, Permission permission) async {
    await tester.ensureVisible(tick(permission));
    await act(tester, api, () => tester.tap(tick(permission)));
  }

  testWidgets('going back while a permission is being saved, the home reads only after it is saved, so it never shows the old one', (tester) async {
    final api = await openScreen(tester);
    final saved = Completer<void>();
    api.holdWrites = saved.future;

    await toggle(tester, api, Permission.approveEntries);
    api.sentReads.clear();
    await act(tester, api, () => tester.pageBack());
    await actWhileWaiting(tester, api, () => tester.pageBack());
    expect(api.sentReads, isNot(contains('/projects')));

    saved.complete();
    await act(tester, api, () async {});

    expect(api.sentReads, contains('/projects'));
  });

  testWidgets('the screen says whose permissions these are, and ticks every one a project can give, with what they hold ticked', (tester) async {
    await openScreen(tester);

    expect(tester.widget<Text>(find.byKey(UserPermissionsScreen.nameKey)).data, 'B');
    expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en permissions.title');
    expect(tester.widget<Text>(find.byKey(ScreenTitle.subjectKey)).data, 'مشروع A');
    for (final permission in Permission.inAProject) {
      expect(find.byKey(UserPermissionsScreen.permissionKey(permission)), findsOneWidget);
    }
    expect(find.byKey(UserPermissionsScreen.permissionKey(Permission.approveProjects)), findsNothing);
    expect(isTicked(tester, Permission.readProject), isTrue);
    expect(isTicked(tester, Permission.approveEntries), isFalse);
  });

  testWidgets('a tick gives the permission at once, by its name, and unticking takes it away', (tester) async {
    final api = await openScreen(tester);

    await toggle(tester, api, Permission.approveEntries);
    expect(api.sentUserChanges.single.$1, '/projects/project-0/users/user-1/permissions/approveEntries');
    expect(isTicked(tester, Permission.approveEntries), isTrue);
    expect(isTicked(tester, Permission.readProject), isTrue);

    await toggle(tester, api, Permission.approveEntries);
    expect(api.sentUserChanges.last.$1, 'DELETE /projects/project-0/users/user-1/permissions/approveEntries');
    expect(isTicked(tester, Permission.approveEntries), isFalse);
  });

  testWidgets('a refusal shows its word in a SnackBar, and nothing changes', (tester) async {
    final api = await openScreen(tester);

    api.userAnswer = (status: 409, code: 'lastManager');
    await toggle(tester, api, Permission.readProject);

    expect(tester.widget<Text>(find.byKey(messageKeyOf('users.lastManager').label)).data, 'en users.lastManager');
    expect(isTicked(tester, Permission.readProject), isTrue);
  });

  testWidgets('unticking See the project takes them off the list', (tester) async {
    final api = await openScreen(tester);

    await toggle(tester, api, Permission.readProject);
    expect(find.byKey(UserPermissionsScreen.nameKey), findsNothing);

    await act(tester, api, () => tester.pageBack());
    expect(find.byKey(UsersScreen.rowKey('user-1')), findsNothing);
    expect(find.byKey(UsersScreen.rowKey('user-0')), findsOneWidget);
  });

  /// The table of رأس المال named [name].
  String tableNamed(FakeApi api, String name) => api.tablesOf('project-0', api.categories['project-0']!.single['id']! as String).singleWhere((table) => table['name'] == name)['id']! as String;

  Future<CheckboxListTile> tableTick(WidgetTester tester, String tableId) async {
    await bringIntoView(tester, find.byKey(TableTicks.tableKey(tableId)));
    return tester.widget<CheckboxListTile>(find.byKey(TableTicks.tableKey(tableId).body));
  }

  testWidgets('redix-api #184, #193 R33: the tables of رأس المال are ticked as any sheet\'s, every one seen until unticked', (tester) async {
    final api = await openScreen(tester);

    expect((await tableTick(tester, tableNamed(api, 'خالد'))).value, isTrue);
    expect((await tableTick(tester, tableNamed(api, 'سعد'))).value, isTrue);
  });

  testWidgets('redix-api #208 R15: the ticks of each feature sit under its name, the report ticks under التقارير', (tester) async {
    await openScreen(tester);
    final heading = find.byKey(PermissionTicks.groupKey(PermissionGroup.reports));

    await tester.scrollUntilVisible(find.byKey(UserPermissionsScreen.permissionKey(Permission.generateReports)), 100);

    expect(heading, findsOneWidget);
    final above = tester.getTopLeft(heading).dy;
    expect(above, lessThan(tester.getTopLeft(find.byKey(UserPermissionsScreen.permissionKey(Permission.seeReports))).dy));
    expect(tester.getTopLeft(find.byKey(UserPermissionsScreen.permissionKey(Permission.transferMoney))).dy, lessThan(above));
  });

  testWidgets('redix-api #184: unticking a table sends it unseen at once, and ticking it sends it seen', (tester) async {
    final api = await openScreen(tester);
    final khaled = tableNamed(api, 'خالد');
    await tableTick(tester, khaled);

    await act(tester, api, () => tester.tap(find.byKey(TableTicks.tableKey(khaled).body)));
    expect(api.sentUserChanges.last.$1, '/projects/project-0/users/user-1/tables');
    expect(api.sentUserChanges.last.$2, {'seen': false, 'tableIds': [khaled]});
    expect((await tableTick(tester, khaled)).value, isFalse);

    await act(tester, api, () => tester.tap(find.byKey(TableTicks.tableKey(khaled).body)));
    expect(api.sentUserChanges.last.$2, {'seen': true, 'tableIds': [khaled]});
  });

  testWidgets('redix-api #184 D2, #208 D6: for someone who ticks the tables every table stands gray, the hint saying they see every one', (tester) async {
    final api = await openScreen(tester, permissions: [...member, 'tickTables']);

    expect((await tableTick(tester, tableNamed(api, 'سعد'))).onChanged, isNull);
    expect(tester.widget<Text>(find.byKey(TableTicks.headingKey.subtitle)).data, contains('en permissions.managerSeesEveryTable'));
  });

  testWidgets('findings row 669: for whoever does not remove users «قراءة المشروع» stands gray, the hint saying so, and every other tick still works', (tester) async {
    await openScreen(tester, openerHolds: [for (final name in managerAndFinance) if (name != 'removeUsers') name]);

    expect(tester.widget<CheckboxListTile>(tick(Permission.readProject)).onChanged, isNull);
    expect(tester.widget<CheckboxListTile>(tick(Permission.recordEntries)).onChanged, isNotNull);
    expect(tester.widget<Text>(find.byKey(UserPermissionsScreen.hintKey)).data, contains('en permissions.removeUsers'));
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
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
  /// B's Permissions, B holding [permissions], a partner's login when [partnerOfB] (redix-api #184 D3).
  Future<FakeApi> openScreen(WidgetTester tester, {List<String> permissions = reader, bool partnerOfB = false}) async {
    final api = FakeApi()..addProject('مشروع A');
    api
      ..addPartner('project-0', 'خالد', userId: partnerOfB ? 'user-1' : '')
      ..addPartner('project-0', 'سعد');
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

  String partnerId(FakeApi api, String name) => api.partners['project-0']!.singleWhere((partner) => partner['name'] == name)['id']! as String;

  /// Opens رأس المال among the tables, whose partners' ticks then show (redix-api #184).
  Future<void> openCapital(WidgetTester tester, FakeApi api) async {
    await bringIntoView(tester, find.byKey(TableTicks.categoryKey('category-capital')));
    await act(tester, api, () => tester.tap(find.byKey(TableTicks.categoryKey('category-capital'))));
  }

  Future<CheckboxListTile> tableTick(WidgetTester tester, String tableId) async {
    await bringIntoView(tester, find.byKey(TableTicks.tableKey(tableId)));
    return tester.widget<CheckboxListTile>(find.byKey(TableTicks.tableKey(tableId).body));
  }

  testWidgets('redix-api #184: the partners are ticked among the tables, every one seen until unticked, and no capital tick is left', (tester) async {
    final api = await openScreen(tester);
    await openCapital(tester, api);

    expect((await tableTick(tester, partnerId(api, 'خالد'))).value, isTrue);
    expect((await tableTick(tester, partnerId(api, 'سعد'))).value, isTrue);
    expect(find.byKey(const Key('permissions.capitalGroup')), findsNothing);
  });

  testWidgets('redix-api #131: the two report ticks sit under التقارير', (tester) async {
    await openScreen(tester);
    final heading = find.byKey(PermissionTicks.reportsGroupKey);

    await tester.scrollUntilVisible(find.byKey(UserPermissionsScreen.permissionKey(Permission.generateReports)), 100);

    expect(heading, findsOneWidget);
    final above = tester.getTopLeft(heading).dy;
    expect(above, lessThan(tester.getTopLeft(find.byKey(UserPermissionsScreen.permissionKey(Permission.seeReports))).dy));
    expect(tester.getTopLeft(find.byKey(UserPermissionsScreen.permissionKey(Permission.moveMoney))).dy, lessThan(above));
  });

  testWidgets('redix-api #184: unticking a partner sends it unseen at once, and ticking it sends it seen', (tester) async {
    final api = await openScreen(tester);
    await openCapital(tester, api);
    final khaled = partnerId(api, 'خالد');
    await tableTick(tester, khaled);

    await act(tester, api, () => tester.tap(find.byKey(TableTicks.tableKey(khaled).body)));
    expect(api.sentUserChanges.last.$1, '/projects/project-0/users/user-1/tables');
    expect(api.sentUserChanges.last.$2, {'seen': false, 'tableIds': [khaled]});
    expect((await tableTick(tester, khaled)).value, isFalse);

    await act(tester, api, () => tester.tap(find.byKey(TableTicks.tableKey(khaled).body)));
    expect(api.sentUserChanges.last.$2, {'seen': true, 'tableIds': [khaled]});
  });

  testWidgets('redix-api #184 D2: for someone managing the users every table stands gray, the hint saying they see every one', (tester) async {
    final api = await openScreen(tester, permissions: const ['readProject', 'manageUsers']);
    await openCapital(tester, api);

    expect((await tableTick(tester, partnerId(api, 'سعد'))).onChanged, isNull);
    expect(tester.widget<Text>(find.byKey(TableTicks.headingKey.subtitle)).data, contains('en permissions.managerSeesEveryTable'));
  });

  testWidgets("redix-api #184 D3: a partner's own table stands gray for them, the hint saying they always see it, and the others can change", (tester) async {
    final api = await openScreen(tester, partnerOfB: true);
    await openCapital(tester, api);

    expect((await tableTick(tester, partnerId(api, 'خالد'))).onChanged, isNull);
    expect((await tableTick(tester, partnerId(api, 'سعد'))).onChanged, isNotNull);
    expect(tester.widget<Text>(find.byKey(TableTicks.headingKey.subtitle)).data, contains('en permissions.partnerSeesOwnTable'));
  });
}

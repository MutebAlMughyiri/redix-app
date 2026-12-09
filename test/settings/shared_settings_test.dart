// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/default_project_sheet.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/words/language_switch.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/users/my_permissions_screen.dart';
import 'package:redix/users/permission_ticks.dart';
import 'package:redix/users/table_ticks.dart';
import 'package:redix/auth/permission.dart';

import '../app_harness.dart';
import '../app_harness.dart' as harness;
import 'package:redix/ui/api_list_body.dart';

void main() {
  Future<void> openSettings(WidgetTester tester, FakeApi api) async {
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
  }

  testWidgets('the owner, 8 and 9 Nov 2026: the home opens Settings from a gear in its top bar, colored by the theme, and the project card has no Settings button', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);

    final icon = find.byKey(HomeScreen.sharedSettingsKey('project-0'));
    expect(isInTitleBar(tester, HomeScreen.sharedSettingsKey('project-0')), isTrue);
    final gear = tester.widget<Icon>(find.byKey(HomeScreen.sharedSettingsKey('project-0').icon));
    expect((gear.icon, gear.color), (Icons.settings_outlined, null), reason: 'a color of its own would not follow a light or a dark theme');
    expect(find.byKey(HomeScreen.sharedSettingsKey('project-0').label), findsNothing);

    await act(tester, api, () => tester.tap(icon));

    expect(find.byKey(SharedSettingsScreen.switchProjectKey), findsOneWidget);
  });

  testWidgets('redix-app #110 R3: no Settings row shows an icon before its title; a row that opens a page keeps its chevron', (tester) async {
    await openSettings(tester, FakeApi()..permissions = admin);

    final icons = tester.widgetList<Icon>(find.descendant(of: find.byKey(SharedSettingsScreen.bodyKey), matching: find.byType(Icon)));
    expect(
      {for (final icon in icons) icon.icon},
      {Icons.chevron_right, Icons.arrow_drop_down, Icons.check},
      reason: 'the chevrons, the arrow of Entries shown\'s choice, and the check Flutter draws on the chosen language and appearance',
    );
    expect(find.byKey(SharedSettingsScreen.switchProjectKey.icon), findsNothing);
  });

  testWidgets('the admin sees Switch project, the default project and Registered projects', (tester) async {
    await openSettings(tester, FakeApi()..permissions = admin);

    expect(find.byKey(SharedSettingsScreen.switchProjectKey), findsOneWidget);
    expect(find.byKey(SharedSettingsScreen.defaultProjectKey), findsOneWidget);
    expect(find.byKey(SharedSettingsScreen.registeredKey), findsOneWidget);
  });

  testWidgets('redix-api #208 R1: anyone else sees Switch project and the default project, and the registered projects gray, saying why', (tester) async {
    await openSettings(tester, FakeApi());

    expect(find.byKey(SharedSettingsScreen.switchProjectKey), findsOneWidget);
    expect(find.byKey(SharedSettingsScreen.defaultProjectKey), findsOneWidget);
    expect(isEnabled(tester, SharedSettingsScreen.registeredKey), isFalse);
    expect(tester.widget<Text>(find.byKey(SharedSettingsScreen.registeredKey.subtitle)).data, 'en permissions.needs «en permissions.approveProjects»');
  });

  testWidgets('the owner, 9 Nov 2026: opened from a project, Settings shows the role name typed there beside the email; from the project list, the email alone', (tester) async {
    final api = FakeApi()..addProject('مشروع A', roleName: 'مدير المشروع');
    await openProject(tester, api);
    await harness.openSettings(tester, api);

    expect(tester.widget<Text>(find.byKey(SharedSettingsScreen.whoKey.subtitle)).data, 'owner@example.com · مدير المشروع');

    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.switchProjectKey)));
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    expect(tester.widget<Text>(find.byKey(SharedSettingsScreen.whoKey.subtitle)).data, 'owner@example.com');
  });

  testWidgets('the owner, 9 Nov 2026: Settings shows the account itself, with no My account or language row to open first', (tester) async {
    await openSettings(tester, FakeApi());

    for (final key in [SharedSettingsScreen.whoKey, SharedSettingsScreen.languageKey, LanguageSwitch.choiceKey, SharedSettingsScreen.biometricsKey, SharedSettingsScreen.myDetailsKey, SharedSettingsScreen.signOutKey]) {
      expect(find.byKey(key), findsOneWidget, reason: '$key');
    }
    expect(find.text('en myAccount.title'), findsNothing);
  });

  testWidgets('Switch project goes back to the list', (tester) async {
    final api = FakeApi();
    await openSettings(tester, api);

    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.switchProjectKey)));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(find.byKey(SharedSettingsScreen.switchProjectKey), findsNothing);
  });

  testWidgets('Registered projects opens from Settings', (tester) async {
    final api = FakeApi()..permissions = admin;
    await openSettings(tester, api);

    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.registeredKey)));

    expect(find.byKey(ApiListBody.emptyKey), findsOneWidget);
  });

  bool? isTicked(WidgetTester tester, String id) => tester.widget<CheckboxListTile>(find.byKey(DefaultProjectSheet.optionKey(id))).value;

  Future<FakeApi> openDefaultProject(WidgetTester tester) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..addProject('مشروع B')
      ..addProject('مشروع C', status: 'pendingApproval')
      ..addProject('مشروع D', status: 'rejected');
    await openSettings(tester, api);
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.defaultProjectKey)));
    return api;
  }

  testWidgets('Default project lists every approved project with a tick, the default ticked, and none waiting or rejected', (tester) async {
    final api = await openDefaultProject(tester);
    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-1'))));

    expect(find.byKey(DefaultProjectSheet.titleKey), findsOneWidget);
    expect((isTicked(tester, 'project-0'), isTicked(tester, 'project-1')), (false, true));
    expect(find.byKey(DefaultProjectSheet.optionKey('project-2')), findsNothing);
    expect(find.byKey(DefaultProjectSheet.optionKey('project-3')), findsNothing);
  });

  testWidgets('redix-api #126 D2: Default project offers no tick for a project the user was made inactive in, and keeps the tick of one he is active in', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.makeInactive(api.addProject('مشروع B'));
    await openSettings(tester, api);
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.defaultProjectKey)));

    expect(find.byKey(DefaultProjectSheet.optionKey('project-0')), findsOneWidget);
    expect(find.byKey(DefaultProjectSheet.optionKey('project-1')), findsNothing);
  });

  testWidgets('AC-37.1: ticking a project makes it the default and a message says so; ticking another moves it', (tester) async {
    final api = await openDefaultProject(tester);

    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-0'))));
    expect(api.sentProjectChanges.last.$1, '/projects/project-0/default');
    expect(isTicked(tester, 'project-0'), isTrue);
    expect(tester.widget<Text>(find.byKey(messageKeyOf('projects.defaultSet').label)).data, 'en projects.defaultSet');

    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-1'))));
    expect(api.sentProjectChanges.last.$1, '/projects/project-1/default');
    expect((isTicked(tester, 'project-0'), isTicked(tester, 'project-1')), (false, true));
  });

  testWidgets('unticking the default clears it, so sign-in shows the list', (tester) async {
    final api = await openDefaultProject(tester);
    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-0'))));

    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-0'))));

    expect(api.sentProjectChanges.last.$1, 'DELETE /projects/default');
    expect(api.defaultProjectId, '');
    expect(isTicked(tester, 'project-0'), isFalse);
  });

  testWidgets('a refused tick says why, and nothing is ticked', (tester) async {
    final api = await openDefaultProject(tester);
    api.projectAnswer = (status: 403, code: '');

    await act(tester, api, () => tester.tap(find.byKey(DefaultProjectSheet.optionKey('project-0'))));

    expect(tester.widget<Text>(find.byKey(messageKeyOf('projects.refused').label)).data, 'en projects.refused');
    expect((isTicked(tester, 'project-0'), isTicked(tester, 'project-1')), (false, false));
  });

  testWidgets("the owner, 9 Nov 2026: a project's More info, permissions, users and payment methods open from its home, beside loading its project file (redix-api #132), and Settings holds none of them", (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);

    for (final key in [HomeScreen.projectInfoKey('project-0'), HomeScreen.myPermissionsKey('project-0'), HomeScreen.usersKey('project-0'), HomeScreen.paymentMethodsKey('project-0')]) {
      await showProjectSetting(tester, key);
      expect(isEnabled(tester, key), isTrue, reason: '$key');
    }
    await openProjectInfo(tester, api);
    await bringIntoView(tester, find.byKey(ProjectInfoScreen.importFileKey));
    expect(isEnabled(tester, ProjectInfoScreen.importFileKey), isTrue);
    expect(tester.widget<Text>(find.byKey(ProjectInfoScreen.importFileKey.label)).data, 'en projects.importFile');
    await act(tester, api, () => tester.pageBack());

    await harness.openSettings(tester, api);
    for (final word in ['projectInfo.title', 'permissions.mine', 'users.title', 'categories.title', 'paymentMethods.title', 'projects.importFile']) {
      expect(find.text('en $word'), findsNothing, reason: word);
    }
  });

  testWidgets('the owner, 9 Nov 2026: صلاحياتي on the home shows every permission, those the person holds ticked, and none can be changed there', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: field);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.myPermissionsKey('project-0'));
    expect(tester.widget<Text>(find.byKey(HomeScreen.myPermissionsKey('project-0').label)).data, 'en permissions.mine');

    await scrollAndTap(tester, api, HomeScreen.myPermissionsKey('project-0'));

    expect(find.byKey(MyPermissionsScreen.hintKey), findsOneWidget);
    for (final permission in Permission.inAProject) {
      final tick = tester.widget<CheckboxListTile>(find.byKey(MyPermissionsScreen.permissionKey(permission).body));
      expect(tick.value, field.contains(permission.name), reason: permission.name);
      expect(tick.onChanged, isNull, reason: permission.name);
    }
  });

  testWidgets('redix-api #184: صلاحياتي shows each table of رأس المال, ticked while seen, and none can be unticked there', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: field);
    final khaled = FakeApi.tableIdsOf(api.addCapital('project-0', ['خالد'])).last;
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.myPermissionsKey('project-0'));
    await scrollAndTap(tester, api, HomeScreen.myPermissionsKey('project-0'));
    await bringIntoView(tester, find.byKey(TableTicks.tableKey(khaled)));

    final tick = tester.widget<CheckboxListTile>(find.byKey(TableTicks.tableKey(khaled).body));
    expect(tick.value, isTrue);
    expect(tick.onChanged, isNull);
  });

  testWidgets('the owner, 12 Nov 2026: صلاحياتي is searched: what was typed keeps the permissions whose name or what it allows holds it, the reports heading over a report tick kept', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: field);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.myPermissionsKey('project-0'));

    await searchFor(tester, api, 'approveEntries');
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.approveEntries)), findsOneWidget);
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.recordEntries)), findsNothing);
    expect(find.byKey(PermissionTicks.groupKey(PermissionGroup.reports)), findsNothing);

    await searchFor(tester, api, 'seeReportsHint');
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.seeReports)), findsOneWidget);
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.generateReports)), findsNothing);
    expect(find.byKey(PermissionTicks.groupKey(PermissionGroup.reports)), findsOneWidget);

    await searchFor(tester, api, '');
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.inAProject.first)), findsOneWidget);
    expect(find.byKey(MyPermissionsScreen.permissionKey(Permission.recordEntries)), findsOneWidget);
  });
}

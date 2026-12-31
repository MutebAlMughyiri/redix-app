// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/api_object_body.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';
import 'package:redix/ui/api_list_body.dart';

void main() {
  Future<void> openHome(WidgetTester tester, FakeApi api) async {
    await openProject(tester, api);
  }

  const keptDirect = '{"accessToken": "kept-access", "refreshToken": "kept-refresh", "defaultProjectId": "project-0"}';

  testWidgets('a card opens its home, whose title names it, and back returns to the list', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openHome(tester, api);

    expect(text(tester, HomeScreen.titleKey), 'مشروع A');

    await act(tester, api, () => tester.pageBack());
    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
  });

  testWidgets('the owner, 9 Nov 2026: the role name typed for the signed-in user shows under the project name, and nothing shows where none was typed', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A', roleName: 'مدير المشروع')
      ..addProject('مشروع B');
    await openHome(tester, api);

    expect(text(tester, HomeScreen.titleKey), 'مشروع A');
    expect(text(tester, HomeScreen.roleNameKey), 'مدير المشروع');

    await act(tester, api, () => tester.pageBack());
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-1'))));
    expect(text(tester, HomeScreen.titleKey), 'مشروع B');
    expect(find.byKey(HomeScreen.roleNameKey), findsNothing);
  });

  testWidgets('AC-36.2: the buttons follow the permissions in the open project', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..addProject('مشروع B', permissions: member);
    await openHome(tester, api);
    await showProjectSetting(tester, HomeScreen.usersKey('project-0'));
    expect(find.byKey(HomeScreen.usersKey('project-0')), findsOneWidget);

    await act(tester, api, () => tester.pageBack());
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-1'))));

    for (final (key, works) in [(HomeScreen.projectInfoKey('project-1'), isTrue), (HomeScreen.usersKey('project-1'), isFalse)]) {
      await showProjectSetting(tester, key);
      expect(isEnabled(tester, key), works);
    }
  });

  testWidgets('AC-37.1: with a default, the app opens that project at start, with no back arrow', (tester) async {
    final api = FakeApi()
      ..defaultProjectId = 'project-0'
      ..addProject('مشروع A');

    await pumpRedix(tester, api, stored: {'session': keptDirect});

    expect(text(tester, HomeScreen.titleKey), 'مشروع A');
    expect(GoRouter.of(tester.element(find.byKey(HomeScreen.titleKey))).canPop(), isFalse, reason: 'nothing behind the home, so no back arrow');
  });

  testWidgets('Switch project reaches the list from a project opened directly, and stays there', (tester) async {
    final api = FakeApi()
      ..defaultProjectId = 'project-0'
      ..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptDirect});

    await openSettings(tester, api);
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.switchProjectKey)));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(find.byKey(HomeScreen.titleKey), findsNothing);
  });

  testWidgets('the owner, 31 Dec 2026: Switch project from a project opened directly opens the chosen project\'s home, its entries read for it, not left empty', (tester) async {
    final api = FakeApi()
      ..defaultProjectId = 'project-0'
      ..addProject('مشروع A')
      ..addProject('مشروع B');
    final entry = api.addEntry()['id']! as String;
    await pumpRedix(tester, api, stored: {'session': keptDirect});

    await openSettings(tester, api);
    await act(tester, api, () => tester.tap(find.byKey(SharedSettingsScreen.switchProjectKey)));
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-1'))));

    expect(text(tester, HomeScreen.titleKey), 'مشروع B');
    expect(find.byKey(EntriesScreen.rowKey(entry)), findsOneWidget);
    expect(find.byKey(HomeScreen.entriesEmptyKey('project-1')), findsNothing);
  });

  testWidgets('redix-app #122 D14: a project taken away while it is open returns to the list at the next read of the projects', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openHome(tester, api);

    await openSettings(tester, api);
    api.projects.clear();
    await act(tester, api, () => tester.pageBack());
    await act(tester, api, () => tester.drag(listRows, const Offset(0, 3000)));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
  });

  testWidgets('redix-api #126 R4: made inactive in the open project, the project list replaces its screens at the next renewal, the project gray on it', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openHome(tester, api);
    await openProjectInfo(tester, api);
    await sendToBackground(tester, api);

    api.makeInactive(api.projects.single);
    await bringBack(tester, api);

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(find.byKey(ProjectInfoScreen.nameKey), findsNothing);
    expect(find.byKey(HomeScreen.titleKey), findsNothing);
    expect(text(tester, ProjectsScreen.detailsKey('project-0')), 'en projects.inactive');
  });

  testWidgets('redix-api #126 R4: still active in the open project, a renewal leaves its screens where they were', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openHome(tester, api);
    await openProjectInfo(tester, api);
    await sendToBackground(tester, api);

    await bringBack(tester, api);

    expect(api.refreshes, 2, reason: 'one renewal on opening the app, one on coming back');
    expect(find.byKey(ProjectInfoScreen.nameKey), findsOneWidget);
    expect(find.byKey(ProjectsScreen.titleKey), findsNothing);
  });

  testWidgets('with no network and nothing kept the home shows the project the list read and says its figures cannot be read, and Try again reads them (redix-app #122 R6)', (tester) async {
    final store = MemoryStore();
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);

    api.online = false;
    await store.clear('copies');
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
    expect(find.byKey(HomeScreen.cardKey('project-0')), findsOneWidget);
    expect(text(tester, ApiListBody.messageKey), 'en summary.loadFailed');

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));
    expect(find.byKey(ApiListBody.messageKey), findsNothing);
  });

  testWidgets('R1: the home shows no start date, status or units, only its buttons', (tester) async {
    final api = FakeApi()..addProject('مشروع A', units: ['الفلة الغربية']);
    await openHome(tester, api);

    for (final key in [ProjectInfoScreen.detailsKey, ProjectInfoScreen.statusKey, ProjectInfoScreen.unitKey('project-0-unit-0'), ProjectInfoScreen.noUnitsKey, HomeScreen.finishedKey('project-0')]) {
      expect(find.byKey(key), findsNothing, reason: '$key');
    }
    await showProjectSetting(tester, HomeScreen.accountsKey('project-0'));
    expect(find.byKey(HomeScreen.accountsKey('project-0')), findsOneWidget);
    expect(find.byKey(HomeScreen.sharedSettingsKey('project-0')), findsOneWidget);
  });

  testWidgets('entries that cannot be read say so on the home, never that there are none', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..addEntry(status: 'approved')
      ..unreachable.add('/projects/project-0/entries');

    await openProject(tester, api);

    expect(text(tester, HomeScreen.entriesEmptyKey('project-0')), 'en entries.loadFailed');
  });

  testWidgets('a project with no entries says so on the home', (tester) async {
    await openProject(tester, FakeApi()..addProject('مشروع A'));

    expect(text(tester, HomeScreen.entriesEmptyKey('project-0')), 'en entries.empty');
  });

  testWidgets('R13: a finished project stays listed, and its home says in one line that it is finished and read-only', (tester) async {
    final api = FakeApi()..addProject('مشروع E', status: 'finished', units: ['الفلة الشرقية']);
    await openHome(tester, api);

    expect(tester.widget<Text>(find.byKey(HomeScreen.finishedKey('project-0').title)).data, 'en projects.finished · en projects.readOnly');
    expect(isEnabled(tester, HomeScreen.addEntryKey('project-0')), isFalse);
  });

  testWidgets('redix-api #208 R1: a reader or a field supervisor has More info and their permissions on the home, Users and Payment methods gray', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: reader);
    await openHome(tester, api);

    await showProjectSetting(tester, HomeScreen.projectInfoKey('project-0'));
    expect(find.byKey(HomeScreen.projectInfoKey('project-0')), findsOneWidget);
    await showProjectSetting(tester, HomeScreen.myPermissionsKey('project-0'));
    expect(find.byKey(HomeScreen.myPermissionsKey('project-0')), findsOneWidget);
    await showProjectSetting(tester, HomeScreen.usersKey('project-0'));
    expect(isEnabled(tester, HomeScreen.usersKey('project-0')), isFalse);
    await showProjectSetting(tester, HomeScreen.paymentMethodsKey('project-0'));
    expect(isEnabled(tester, HomeScreen.paymentMethodsKey('project-0')), isFalse);
  });

  testWidgets('redix-api #208 R1: whoever only sees the users has Users, and More info offers them Add unit and Close gray', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: [...member, 'seeUsers']);
    await openHome(tester, api);

    await showProjectSetting(tester, HomeScreen.usersKey('project-0'));
    expect(isEnabled(tester, HomeScreen.usersKey('project-0')), isTrue);
    await scrollAndTap(tester, api, HomeScreen.projectInfoKey('project-0'));
    expect(isEnabled(tester, ProjectInfoScreen.addUnitKey), isFalse);
    expect(isEnabled(tester, ProjectInfoScreen.closeKey), isFalse);
  });

  testWidgets('redix-api #208 R1: whoever adds units and closes the project but does not see its users has Add unit and Close in More info, Users gray', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: [...member, 'addUnits', 'closeProject']);
    await openHome(tester, api);

    await showProjectSetting(tester, HomeScreen.usersKey('project-0'));
    expect(isEnabled(tester, HomeScreen.usersKey('project-0')), isFalse);
    await scrollAndTap(tester, api, HomeScreen.projectInfoKey('project-0'));
    expect(isEnabled(tester, ProjectInfoScreen.addUnitKey), isTrue);
    expect(isEnabled(tester, ProjectInfoScreen.closeKey), isTrue);
  });

  testWidgets('findings row 397: while the summary is read for the first time, its card waits with a spinner rather than drawing zeros', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A', permissions: managerAndFinance)
      ..heldSummary = Completer<void>();
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await actWhileWaiting(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));

    expect(find.byKey(ApiObjectBody.loadingKey), findsOneWidget);
    api.heldSummary.complete();
    await act(tester, api, () async {});
    expect(find.byKey(ApiObjectBody.loadingKey), findsNothing);
  });

  testWidgets('findings row 399: an approved entry swiped away on the home reads the accounts again, so the custody card follows', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    final entry = api.addEntry(status: 'approved');
    await openHome(tester, api);
    api.sentReads.clear();

    await swipeToRemove(tester, api, EntriesScreen.rowKey(entry['id']! as String));

    expect(api.sentReads, contains('/projects/project-0/accounts/offered'));
  });

  testWidgets('Users stays on a finished project, and pulling the home down reads what the person holds again (redix-app #122 R8)', (tester) async {
    final api = FakeApi()..addProject('مشروع A', status: 'finished', permissions: [...member, 'seeUsers']);
    await openHome(tester, api);

    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    api.projects.single['permissions'] = member;
    await act(tester, api, () => tester.pageBack());
    await act(tester, api, () => tester.drag(listRows, const Offset(0, 3000)));

    await showProjectSetting(tester, HomeScreen.usersKey('project-0'));
    expect(isEnabled(tester, HomeScreen.usersKey('project-0')), isFalse);
  });
}

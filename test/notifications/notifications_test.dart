// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/projects/registered_projects_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/users/my_permissions_screen.dart';

import '../app_harness.dart';

void main() {
  Future<FakeApi> openList(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = field}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    arrange(api);
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(NotificationsBell.buttonKey)));
    return api;
  }

  testWidgets('the bell counts what was not seen', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api
      ..addNotification()
      ..addNotification(isRead: true);
    await pumpRedix(tester, api, stored: {'session': keptSession});

    final badge = tester.widget<Badge>(find.byKey(NotificationsBell.buttonKey.label));
    expect((badge.isLabelVisible, (badge.label! as Text).data), (true, '1'));
  });

  testWidgets('UC-036: coming back to the screen, the bell counts what was told meanwhile (the owner, 28 Dec 2026)', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await sendToBackground(tester, api);
    api.addNotification();

    await bringBack(tester, api);

    final badge = tester.widget<Badge>(find.byKey(NotificationsBell.buttonKey.label));
    expect((badge.isLabelVisible, (badge.label! as Text).data), (true, '1'));
  });

  testWidgets('UC-036: going behind another app leaves the count as it was, until the app comes back', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    api.addNotification();

    await sendToBackground(tester, api);

    expect(tester.widget<Badge>(find.byKey(NotificationsBell.buttonKey.label)).isLabelVisible, isFalse);
    await bringBack(tester, api);
  });

  testWidgets("the owner, 29 Dec 2026: a notification about a project no longer in the list says its day on the phone's own clock", (tester) async {
    await openList(tester, (api) {
      api.addNotification(kind: 'removedFromProject');
      api.notificationRows.first
        ..['projectId'] = 'project-gone'
        ..['at'] = '2026-11-05T22:30:00Z';
    });

    expect(text(tester, NotificationsScreen.rowKey('notification-0').subtitle), 'مشروع A · ${formatDate(DateTime.utc(2026, 11, 5, 22, 30).toLocal())}');
  });

  testWidgets("findings row 418: a notification about a project in the list says its day on that project's clock, whatever the phone's", (tester) async {
    await openList(tester, (api) {
      api.projects.first['utcOffsetMinutes'] = 480;
      api.addNotification();
      api.notificationRows.first['at'] = '2026-11-05T17:30:00Z';
    });

    expect(text(tester, NotificationsScreen.rowKey('notification-0').subtitle), 'مشروع A · 06.11.2026');
  });

  testWidgets('the list says what happened, in which project, in the words of the phone', (tester) async {
    await openList(tester, (api) => api.addNotification(kind: 'entryRejected'));

    expect(tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').title)).data, 'en notifications.entryRejected');
    expect(tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').subtitle)).data, contains('مشروع A'));
  });

  testWidgets('UC-036, the owner 31 Dec 2026: with one project open, the bell counts what another of the person\'s projects told them, and the list names that project, not the open one', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..addProject('مشروع B')
      ..addNotification(kind: 'entryRejected', projectId: 'project-1', projectName: 'مشروع B');
    await openProject(tester, api);

    final badge = tester.widget<Badge>(find.byKey(NotificationsBell.buttonKey.label));
    expect(find.byKey(HomeScreen.titleKey), findsOneWidget);
    expect((badge.isLabelVisible, (badge.label! as Text).data), (true, '1'));
    await act(tester, api, () => tester.tap(find.byKey(NotificationsBell.buttonKey)));
    final where = tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').subtitle)).data!;
    expect((where.contains('مشروع B'), where.contains('مشروع A')), (true, false));
  });

  testWidgets('UC-036: a notification about an entry names the entry by its number (the owner, 28 Dec 2026)', (tester) async {
    await openList(tester, (api) => api.addNotification(kind: 'entryRejected', entryNumber: 12));

    expect(tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').title)).data, 'en notifications.entryRejectedNumbered 12');
  });

  testWidgets('UC-036: a notification about no entry names no number', (tester) async {
    await openList(tester, (api) => api.addNotification(kind: 'projectApproved', entryId: emptyGuid));

    expect(tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').title)).data, 'en notifications.projectApproved');
  });

  testWidgets('with nothing told the list says so', (tester) async {
    await openList(tester, (api) {});

    expect(tester.widget<Text>(find.byKey(ApiListBody.emptyKey)).data, 'en notifications.empty');
  });

  testWidgets('AC-20.1: tapping a decision opens the entry, and marks it seen', (tester) async {
    final api = await openList(tester, (api) {
      api
        ..addEntry(status: 'rejected', rejectionReason: 'الصورة غير واضحة')
        ..addNotification(kind: 'entryRejected', entryId: 'entry-0');
    });

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(AddEntryKeys.changeKey), findsOneWidget);
    expect(api.notificationRows.single['isRead'], isTrue);

    await act(tester, api, () => tester.pageBack());
    expect(find.byKey(NotificationsScreen.rowKey('notification-0')), findsOneWidget);
  });

  testWidgets('tapping what waits for a decision opens the inbox', (tester) async {
    final api = await openList(tester, (api) {
      api
        ..addPending()
        ..addNotification(entryId: 'entry-0');
    }, permissions: managerAndFinance);

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(ApprovalsScreen.cardKey('entry-0')), findsOneWidget);
  });

  testWidgets('tapping a decided project goes to the project list, which says why', (tester) async {
    final api = await openList(tester, (api) => api.addNotification(kind: 'projectRejected', entryId: emptyGuid));

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(find.byKey(RegisteredProjectsScreen.nameKey('registered-0')), findsNothing);
  });

  testWidgets('UC-066: tapping a project registered opens Registered projects, where the admin decides it', (tester) async {
    final api = FakeApi()
      ..permissions = admin
      ..addRegistered('مشروع C')
      ..addNotification(kind: 'projectRegistered', entryId: emptyGuid);
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(NotificationsBell.buttonKey)));

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(RegisteredProjectsScreen.nameKey('registered-0')), findsOneWidget);
    expect(api.notificationRows.single['isRead'], isTrue);
  });

  testWidgets('UC-036: tapping an approved entry removed opens the project\'s Home, the entry read no more (the owner, 28 Dec 2026)', (tester) async {
    final api = await openList(tester, (api) => api.addNotification(kind: 'entryRemoved', entryNumber: 7));
    expect(tester.widget<Text>(find.byKey(NotificationsScreen.rowKey('notification-0').title)).data, 'en notifications.entryRemovedNumbered 7');

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(HomeScreen.titleKey), findsOneWidget);
    expect(find.byKey(AddEntryKeys.changeKey), findsNothing);
  });

  testWidgets('UC-036: tapping permissions a manager changed opens My permissions (the owner, 28 Dec 2026)', (tester) async {
    final api = await openList(tester, (api) => api.addNotification(kind: 'permissionsChanged', entryId: emptyGuid));

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(MyPermissionsScreen.hintKey), findsOneWidget);
  });

  testWidgets('UC-036: tapping a removal from a project goes to the project list, though the phone still holds the project (the owner, 28 Dec 2026)', (tester) async {
    final api = await openList(tester, (api) => api.addNotification(kind: 'removedFromProject', entryId: emptyGuid));

    await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(api.notificationRows.single['isRead'], isTrue);
  });
}

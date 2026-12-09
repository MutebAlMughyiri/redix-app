// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/reason_sheet.dart';
import 'package:redix/users/my_permissions_screen.dart';
import 'package:redix/users/permission_request_screen.dart';
import 'package:redix/users/permission_requests_screen.dart';

import '../app_harness.dart';

/// redix-api #112: a person asks from صلاحياتي to change their own permissions, and whoever holds approvePermissionRequests or rejectPermissionRequests approves or refuses it.
void main() {
  const project = 'project-0';
  const sara = reader;

  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// صلاحياتي of a project seen with [permissions].
  Future<FakeApi> onMyPermissions(WidgetTester tester, {List<String> permissions = sara, void Function(FakeApi api)? arrange}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    arrange?.call(api);
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.myPermissionsKey(project));
    return api;
  }

  /// The tick of [permission] on the request screen.
  Future<void> tick(WidgetTester tester, Permission permission) async {
    final tickKey = PermissionRequestScreen.permissionKey(permission).body;
    await tester.ensureVisible(find.byKey(tickKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(tickKey));
    await tester.pumpAndSettle();
  }

  testWidgets('R1, R5, R8: «طلب تغيير» opens the ticks; what is ticked is asked for and what is unticked given up, sent with its reason', (tester) async {
    final api = await onMyPermissions(tester);
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.askKey)));
    expect(isEnabled(tester, PermissionRequestScreen.sendKey), isFalse, reason: 'nothing asked yet');

    await tick(tester, Permission.transferMoney);
    await tick(tester, Permission.seeReports);
    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestScreen.sendKey)));
    expect(text(tester, PermissionRequestScreen.askedKey), 'en permissionRequests.gives en permissions.transferMoney\nen permissionRequests.takes en permissions.seeReports');
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'أنقل المال');
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(api.sentPermissionRequests, [
      {
        'gives': ['transferMoney'],
        'takes': ['seeReports'],
        'reason': 'أنقل المال',
      },
    ]);
    expect(find.byKey(messageKeyOf('permissionRequests.sent')), findsOneWidget);
    expect(find.byType(MyPermissionsScreen), findsOneWidget);
  });

  testWidgets('redix-api #107 step 6, #112 R10: a held permission ticked again is not asked for, and one never held unticked again is not given up, so no request says alreadyHeld or notHeld', (tester) async {
    final api = await onMyPermissions(tester);
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.askKey)));

    for (final permission in [Permission.seeReports, Permission.seeReports, Permission.approveEntries, Permission.approveEntries, Permission.transferMoney]) {
      await tick(tester, permission);
    }
    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestScreen.sendKey)));
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'أنقل المال');
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(api.sentPermissionRequests.single['gives'], ['transferMoney']);
    expect(api.sentPermissionRequests.single['takes'], isEmpty);
  });

  testWidgets("R8, redix-api #107 R2, R8: a reason longer than the API's permissionReasonMaxLength is refused before it is sent, with the API's word", (tester) async {
    config.apply({'permissionReasonMaxLength': '5'});
    addTearDown(() => config.apply({}));
    final api = await onMyPermissions(tester);
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.askKey)));
    await tick(tester, Permission.transferMoney);
    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestScreen.sendKey)));

    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), 'أنقل المال');
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(text(tester, ChangeDialog.messageKey), 'en permissionRequests.invalidReason');
    expect(api.sentPermissionRequests, isEmpty);
  });

  testWidgets('R1: being in the project is not asked for', (tester) async {
    final api = await onMyPermissions(tester, permissions: member);
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.askKey)));

    expect(tester.widget<CheckboxListTile>(find.byKey(PermissionRequestScreen.permissionKey(Permission.readProject).body)).onChanged, isNull);
  });

  testWidgets('redix-api findings row 289: in a finished project «طلب تغيير» still opens the ticks, as its users still change', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: sara, status: 'finished');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.myPermissionsKey(project));
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.askKey)));

    expect(find.byType(PermissionRequestScreen), findsOneWidget);
  });

  testWidgets('R7: a waiting request shows what it asks above the ticks, and withdrawing it sends the withdrawal', (tester) async {
    final api = await onMyPermissions(tester, arrange: (api) => api.myPermissionRequest = [FakeApi.permissionRequestRow(displayName: '')]);

    expect(text(tester, MyPermissionsScreen.requestKey), [
      'en permissionRequests.waiting',
      'en permissionRequests.gives en permissions.transferMoney',
      'en permissionRequests.takes en permissions.seeReports',
      'أنقل المال',
      '18.11.2026 13:00',
    ].join('\n'));
    api.myPermissionRequest = [];
    await act(tester, api, () => tester.tap(find.byKey(MyPermissionsScreen.withdrawKey)));

    expect(api.permissionDecisions.single.$1, '/projects/$project/permission-requests/mine');
    expect(find.byKey(MyPermissionsScreen.requestKey), findsNothing);
  });

  testWidgets('R8: a refused request says why on صلاحياتي', (tester) async {
    await onMyPermissions(tester, arrange: (api) => api.myPermissionRequest = [FakeApi.permissionRequestRow(status: 'rejected', rejectionReason: 'ليس الآن')]);

    expect(text(tester, MyPermissionsScreen.requestKey), 'en permissionRequests.rejected ليس الآن');
    expect(find.byKey(MyPermissionsScreen.withdrawKey), findsNothing);
  });

  /// «طلبات الصلاحيات» of a manager, one request waiting.
  Future<FakeApi> onRequests(WidgetTester tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.waitingPermissionRequests.add(FakeApi.permissionRequestRow());
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.permissionRequestsKey(project));
    return api;
  }

  testWidgets('R3, R4: a manager sees who asks, what and why, and approving sends the approval', (tester) async {
    final api = await onRequests(tester);

    expect(text(tester, PermissionRequestsScreen.rowKey('request-0').title), 'سارة');
    expect(text(tester, PermissionRequestsScreen.rowKey('request-0').subtitle), startsWith('en permissionRequests.gives en permissions.transferMoney\n'));
    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestsScreen.approveKey('request-0'))));

    expect(api.permissionDecisions.single.$1, '/projects/$project/permission-requests/request-0/approve');
    expect(text(tester, messageKeyOf('permissionRequests.approvedDone').label), 'en permissionRequests.approvedDone سارة');
  });

  testWidgets('R8: refusing asks why, and sends it', (tester) async {
    final api = await onRequests(tester);

    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestsScreen.rejectKey('request-0'))));
    expect(text(tester, ReasonSheet.titleKey), 'en permissionRequests.rejectTitle سارة');
    await tester.enterText(find.byKey(ReasonSheet.reasonKey), 'ليس الآن');
    await act(tester, api, () => tester.tap(find.byKey(ReasonSheet.sendKey)));

    expect(api.permissionDecisions.single.$1, '/projects/$project/permission-requests/request-0/reject');
    expect(api.permissionDecisions.single.$2, {'reason': 'ليس الآن'});
  });

  testWidgets("R8, redix-api #107 R2: refusing with an empty reason is refused before it is sent, with the API's word", (tester) async {
    final api = await onRequests(tester);

    await act(tester, api, () => tester.tap(find.byKey(PermissionRequestsScreen.rejectKey('request-0'))));
    await tester.enterText(find.byKey(ReasonSheet.reasonKey), '   ');
    await act(tester, api, () => tester.tap(find.byKey(ReasonSheet.sendKey)));

    expect(text(tester, ReasonSheet.messageKey), 'en permissionRequests.reasonRequired');
    expect(api.permissionDecisions, isEmpty);
  });

  testWidgets('R3, redix-api #208 R1: without seeing the permission requests the card holds «طلبات الصلاحيات» gray', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: sara);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.permissionRequestsKey(project));

    expect(isEnabled(tester, HomeScreen.permissionRequestsKey(project)), isFalse);
  });

  for (final (kind, screen) in [('permissionRequested', PermissionRequestsScreen), ('permissionRequestRejected', MyPermissionsScreen)]) {
    testWidgets('R6: the notice $kind opens $screen', (tester) async {
      final api = FakeApi()..addProject('مشروع A');
      api.addNotification(kind: kind);
      await openProject(tester, api);
      await act(tester, api, () => tester.tap(find.byKey(NotificationsBell.buttonKey)));

      expect(text(tester, NotificationsScreen.rowKey('notification-0').title), 'en notifications.$kind');
      await act(tester, api, () => tester.tap(find.byKey(NotificationsScreen.rowKey('notification-0'))));
      expect(find.byType(screen), findsOneWidget);
    });
  }
}

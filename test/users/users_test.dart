// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/users/users_screen.dart';
import 'package:redix/home/home_screen.dart';

import '../app_harness.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<FakeApi> openProjectUsers(WidgetTester tester, {String personBEmail = '', String personBLastSeenAt = '1900-01-01T00:00:00Z', int utcOffsetMinutes = 180}) async {
    final api = FakeApi();
    api.addProject('مشروع A')['utcOffsetMinutes'] = utcOffsetMinutes;
    final manager = api.addUser('A', username: 'owner');
    final personB = api.addUser('B', username: 'b', mobile: '0500000000', email: personBEmail, lastSeenAt: personBLastSeenAt);
    final disabled = api.addUser('سالم', username: 'salem');
    api
      ..give(manager, 'project-0', managerAndFinance)
      ..give(personB, 'project-0', field)
      ..give(disabled, 'project-0', reader)
      ..makeUserInactive(disabled, 'project-0');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    return api;
  }

  Future<void> choose(WidgetTester tester, FakeApi api, String userId, Key item) async {
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.menuKey(userId))));
    await act(tester, api, () => tester.tap(find.byKey(item)));
  }

  testWidgets('a row shows the name, username and mobile; the username alone when there is no mobile', (tester) async {
    await openProjectUsers(tester);

    expect(text(tester, UsersScreen.nameKey('user-1')), 'B');
    expect(text(tester, UsersScreen.detailsKey('user-1')), 'b · 0500000000');
    expect(text(tester, UsersScreen.detailsKey('user-0')), 'owner');
  });

  testWidgets("redix-api #182, findings row 418: a row says when the person last signed in, on the project's clock, or that they have not signed in yet", (tester) async {
    await openProjectUsers(tester, personBLastSeenAt: '2026-11-23T11:05:00Z');

    expect(text(tester, UsersScreen.lastSeenKey('user-1')), 'en users.lastSeen 23.11.2026 14:05');
    expect(text(tester, UsersScreen.lastSeenKey('user-0')), 'en users.neverSignedIn');
  });

  testWidgets("findings row 418: a project in another zone shows a time on its own clock, as the web does, whatever the phone's", (tester) async {
    await openProjectUsers(tester, personBLastSeenAt: '2026-11-23T11:05:00Z', utcOffsetMinutes: 480);

    expect(text(tester, UsersScreen.lastSeenKey('user-1')), 'en users.lastSeen 23.11.2026 19:05');
  });

  testWidgets('the title names the project, and a row in it shows the roles alone', (tester) async {
    await openProjectUsers(tester);

    expect(text(tester, ScreenTitle.titleKey), 'en users.title');
    expect(text(tester, ScreenTitle.subjectKey), 'مشروع A');
    expect(text(tester, UsersScreen.permissionsLineKey('user-0')), 'en permissions.count');
    expect(text(tester, UsersScreen.permissionsLineKey('user-1')), 'en permissions.count');
  });

  testWidgets('every row has the whole menu, a manager included', (tester) async {
    final api = await openProjectUsers(tester);

    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.menuKey('user-0'))));

    expect(find.byKey(UsersScreen.editKey), findsOneWidget);
    expect(find.byKey(UsersScreen.permissionsKey), findsOneWidget);
    expect(find.byKey(UsersScreen.resetPasswordKey), findsOneWidget);
    expect(find.byKey(UsersScreen.disableKey), findsOneWidget);
    expect(find.byKey(UsersScreen.enableKey), findsNothing);
  });

  testWidgets('redix-api #126 D1: a person active in this project has no badge; one inactive in it shows «معطّل» and offers Enable', (tester) async {
    final api = await openProjectUsers(tester);

    expect(find.byKey(UsersScreen.statusKey('user-1')), findsNothing);
    expect(text(tester, UsersScreen.statusKey('user-2').label), 'en users.disabled');

    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.menuKey('user-2'))));
    expect(find.byKey(UsersScreen.enableKey), findsOneWidget);
    expect(find.byKey(UsersScreen.disableKey), findsNothing);
  });

  testWidgets('disabling asks first, says what it means, and Cancel changes nothing', (tester) async {
    final api = await openProjectUsers(tester);

    await choose(tester, api, 'user-1', UsersScreen.disableKey);
    expect(text(tester, ConfirmDialog.subjectKey), 'B');
    expect(text(tester, ConfirmDialog.explanationKey), 'en users.disableExplain');
    expect(api.sentUserChanges, isEmpty);

    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.cancelKey)));
    expect(api.sentUserChanges, isEmpty);
    expect(find.byKey(UsersScreen.statusKey('user-1')), findsNothing);
  });

  testWidgets("redix-api #126 D1: Disable makes a person inactive through this project's route, listed with «معطّل», and Enable makes them active again through its own", (tester) async {
    final api = await openProjectUsers(tester);

    await choose(tester, api, 'user-1', UsersScreen.disableKey);
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));
    expect(api.sentUserChanges.single.$1, '/projects/project-0/users/user-1/disable');
    expect(text(tester, UsersScreen.statusKey('user-1').label), 'en users.disabled');

    await choose(tester, api, 'user-1', UsersScreen.enableKey);
    expect(api.sentUserChanges.last.$1, '/projects/project-0/users/user-1/enable');
    expect(find.byKey(UsersScreen.statusKey('user-1')), findsNothing);
  });

  testWidgets('redix-api #126 D1: a person inactive in another project shows active in this one, and offers Disable', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..addProject('مشروع B');
    final manager = api.addUser('A', username: 'owner');
    final personB = api.addUser('B', username: 'b');
    api
      ..give(manager, 'project-0', managerAndFinance)
      ..give(personB, 'project-0', field)
      ..give(personB, 'project-1', field)
      ..makeUserInactive(personB, 'project-1');
    await openProject(tester, api);
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));

    expect(find.byKey(UsersScreen.statusKey('user-1')), findsNothing);
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.menuKey('user-1'))));
    expect(find.byKey(UsersScreen.disableKey), findsOneWidget);
    expect(find.byKey(UsersScreen.enableKey), findsNothing);
  });

  testWidgets('redix-api #126 R8: making the last manager inactive is refused with its word in a SnackBar, and they stay active', (tester) async {
    final api = await openProjectUsers(tester);
    await choose(tester, api, 'user-0', UsersScreen.disableKey);

    api.userAnswer = (status: 409, code: 'lastManager');
    await act(tester, api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

    expect(text(tester, messageKeyOf('users.lastManager').label), 'en users.lastManager');
    expect(find.byKey(UsersScreen.statusKey('user-0')), findsNothing);
  });

  testWidgets('Edit sends a mobile typed in Arabic digits in Western digits', (tester) async {
    final api = await openProjectUsers(tester, personBEmail: 'b@example.com');

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editMobileKey), '٠٥٠٠٠٠٠٠٠١');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(api.sentUserChanges.first.$2['mobile'], '0500000001');
  });

  testWidgets('Edit starts from the current name and mobile, and the row shows the change', (tester) async {
    final api = await openProjectUsers(tester, personBEmail: 'b@example.com');

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editNameKey)).controller!.text, 'B');
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editMobileKey)).controller!.text, '0500000000');

    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editNameKey), 'B الأول');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
    expect(api.sentUserChanges.first.$2, {'displayName': 'B الأول', 'mobile': '0500000000', 'email': 'b@example.com'});
    expect(text(tester, UsersScreen.nameKey('user-1')), 'B الأول');
  });

  testWidgets('the owner, 9 Nov 2026: Edit holds the role name in this project, starting from it, sends it alone to the project when the name and mobile stay as they were, so someone also in another project can still be named, and the row shows it beside the username', (tester) async {
    final api = await openProjectUsers(tester);

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editRoleNameKey)).controller!.text, '');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editRoleNameKey), 'مشرف مالي');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    final (path, body) = api.sentUserChanges.single;
    expect((path, body['roleName']), ('PUT /projects/project-0/users/user-1/role-name', 'مشرف مالي'));
    expect(text(tester, UsersScreen.detailsKey('user-1')), 'b · مشرف مالي · 0500000000');

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editRoleNameKey)).controller!.text, 'مشرف مالي');
  });

  testWidgets('redix-api #127 AC-55.1: Edit starts from the email and sends a changed one with the name and mobile', (tester) async {
    final api = await openProjectUsers(tester, personBEmail: 'b@example.com');

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editEmailKey)).controller!.text, 'b@example.com');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editEmailKey), 'b@redix.sa');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    final (path, body) = api.sentUserChanges.single;
    expect(path, 'PUT /users/user-1');
    expect(body, {'displayName': 'B', 'mobile': '0500000000', 'email': 'b@redix.sa'});
  });

  testWidgets('redix-api #127 R9: an email another account holds stays in the dialog saying so', (tester) async {
    final api = await openProjectUsers(tester);
    await choose(tester, api, 'user-1', UsersScreen.editKey);

    api.userAnswer = (status: 409, code: 'emailTaken');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editEmailKey), 'taken@example.com');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(text(tester, ChangeDialog.messageKey), 'en users.emailTaken');
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editEmailKey)).controller!.text, 'taken@example.com');
  });

  testWidgets('a refused edit stays in the dialog with what was typed', (tester) async {
    final api = await openProjectUsers(tester);
    await choose(tester, api, 'user-1', UsersScreen.editKey);

    api.userAnswer = (status: 400, code: 'invalidName');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editNameKey), ' ');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(text(tester, ChangeDialog.messageKey), 'en users.invalidName');
    expect(tester.widget<TextField>(find.byKey(UsersScreen.editNameKey)).controller!.text, ' ');
  });

  testWidgets("redix-api #107 R2: Edit refuses an email the API would refuse in the dialog, with the API's word, and sends nothing", (tester) async {
    final api = await openProjectUsers(tester, personBEmail: 'b@example.com');

    await choose(tester, api, 'user-1', UsersScreen.editKey);
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.editEmailKey), 'b at example');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(text(tester, ChangeDialog.messageKey), 'en users.emailInvalid');
    expect(api.sentUserChanges, isEmpty);
  });

  testWidgets("redix-api #107 R2: Reset password refuses a temporary password the policy refuses in the dialog, with the API's word, and sends nothing", (tester) async {
    final api = await openProjectUsers(tester);

    await choose(tester, api, 'user-1', UsersScreen.resetPasswordKey);
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.resetPasswordFieldKey), 'no-digits');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(text(tester, ChangeDialog.messageKey), 'en users.weakPassword');
    expect(api.sentUserChanges, isEmpty);
  });

  testWidgets('Reset password names the user, says what it means, and sends the temporary password', (tester) async {
    final api = await openProjectUsers(tester);

    await choose(tester, api, 'user-1', UsersScreen.resetPasswordKey);
    expect(text(tester, UsersScreen.resetNameKey), 'B');
    expect(text(tester, UsersScreen.resetExplainKey), 'en users.resetExplain');
    expect(tester.widget<TextField>(find.byKey(UsersScreen.resetPasswordFieldKey)).decoration!.helperText, 'en common.passwordRules', reason: 'redix-api #113');

    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.resetPasswordFieldKey), 'Temporary-2');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
    final (path, body) = api.sentUserChanges.single;
    expect(path, '/users/user-1/reset-password');
    expect(body, {'temporaryPassword': 'Temporary-2'});
  });

  testWidgets('an existing user is added by their username', (tester) async {
    final api = await openProjectUsers(tester);
    api.addUser('ريم', username: 'reem');

    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.addExistingKey)));
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.existingUsernameKey), 'reem');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(api.sentUserChanges.single.$1, '/projects/project-0/users/existing');
    expect(api.sentUserChanges.single.$2, {'username': 'reem'});
    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
    expect(text(tester, UsersScreen.permissionsLineKey('user-3')), 'en permissions.count');
    expect(api.users.last['projects'], [{'projectId': 'project-0', 'name': 'مشروع A', 'isInactive': false, 'permissions': ['readProject'], 'unseenTables': <String>[]}]);
  });

  testWidgets('an unknown username stays in the dialog and says so', (tester) async {
    final api = await openProjectUsers(tester);
    await act(tester, api, () => tester.tap(find.byKey(UsersScreen.addExistingKey)));

    api.userAnswer = (status: 404, code: 'unknownUser');
    await act(tester, api, () async {
      await tester.enterText(find.byKey(UsersScreen.existingUsernameKey), 'nobody');
      await tester.tap(find.byKey(ChangeDialog.saveKey));
    });

    expect(text(tester, ChangeDialog.messageKey), 'en users.unknownUser');
  });

  testWidgets('without a network the list says so, and Try again reads it', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.give(api.addUser('A', username: 'owner'), 'project-0', const ['manageUsers', 'readProject', 'seeAllCapital']);
    await openProject(tester, api);
    api.online = false;
    await scrollAndTap(tester, api, HomeScreen.usersKey('project-0'));
    expect(text(tester, ApiListBody.messageKey), 'en users.loadFailed');

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));
    expect(find.byKey(UsersScreen.rowKey('user-0')), findsOneWidget);
  });
}

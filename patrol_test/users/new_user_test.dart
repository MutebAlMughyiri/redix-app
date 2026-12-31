// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/auth/permission_group.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/users/new_user_screen.dart';
import 'package:redix/users/permission_ticks.dart';
import 'package:redix/users/users_screen.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new manager standing on the New user form, answered.
Future<Person> onTheForm(PatrolIntegrationTester $) async {
  final manager = await Given.manager(project: 'مشروع B', manager: 'ريم');
  await $.fromTheHome(manager, HomeScreen.usersKey(manager.projectId));
  await $.tapOn(UsersScreen.newUserKey);
  await $.reach($(NewUserScreen.nameKey));
  return manager;
}

/// Fills in the form for the person of [email].
Future<void> fillForm(PatrolIntegrationTester $, String email, {String mobile = ''}) async {
  await $.fill(NewUserScreen.emailKey, email);
  await $.fill(NewUserScreen.nameKey, 'B');
  await $.fill(NewUserScreen.mobileKey, mobile.isEmpty ? Given.mobile() : mobile);
}

/// An email no account holds.
String newEmail() => 'b-${Given.unique()}@example.com';

/// Sends the form, returning once the API has answered.
Future<void> send(PatrolIntegrationTester $) async {
  await $.tapOn(NewUserScreen.submitKey);
  await $.answered(NewUserScreen.submitKey);
}

void main() {
  phoneClass('New user (UC-007 and UC-008)', () {
    phoneCase('redix-api #190 R5: a new user is created by their email', ($) async {
      final manager = await onTheForm($);
      await fillForm($, newEmail(), mobile: '0555555555');
      await $.picture('new-user');
      await send($);
      await $.idOf('users.name.', () => Given.userNamed(manager, 'B'));
    });

    phoneCase('redix-api #190 R5: they sign in with a code to that email, and the project is on their list', ($) async {
      final manager = await onTheForm($);
      final email = newEmail();
      await fillForm($, email);
      await send($);
      await $.idOf('users.name.', () => Given.userNamed(manager, 'B'));
      await $.back();
      await $.signOutFromTheHome(manager.projectId);
      await $.signIn(email);
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('redix-api #190 D11: an email an account holds adds that person to the project, under their own name', ($) async {
      final other = await Given.member(await Given.manager());
      final manager = await onTheForm($);
      await $.fill(NewUserScreen.emailKey, other.email);
      await send($);
      await $.reach($(UsersScreen.nameKey(other.id)));
      await $.says(UsersScreen.nameKey(other.id), other.displayName);
      expect(manager.projectId, isNot(other.projectId));
    });

    phoneCase('redix-api #127 AC-55.1: an email that is not one address is refused, and the form stays with what was typed', ($) async {
      await onTheForm($);
      await fillForm($, 'b');
      await send($);
      await $.says(NewUserScreen.messageKey, $.words.usersEmailInvalid);
      await $.goTo($(NewUserScreen.emailKey));
      expect($.typed(NewUserScreen.emailKey), 'b');
    });

    phoneCase('redix-api #190 D11: the email of someone already in the project is refused', ($) async {
      final manager = await onTheForm($);
      final member = await Given.member(manager);
      await fillForm($, member.email);
      await send($);
      await $.says(NewUserScreen.messageKey, $.words.usersAlreadyInProject);
      await $.goUpTo($(NewUserScreen.emailKey));
      expect($.typed(NewUserScreen.emailKey), member.email);
    });

    phoneCase('redix-api #190 R17: a mobile another account holds is refused', ($) async {
      final manager = await onTheForm($);
      final mobile = Given.mobile();
      await Given.member(manager, mobile: mobile);
      await fillForm($, newEmail(), mobile: mobile);
      await send($);
      await $.says(NewUserScreen.messageKey, $.words.usersMobileTaken);
    });

    phoneCase('what is ticked goes with the new user, See the project always ticked', ($) async {
      final manager = await onTheForm($);
      final email = newEmail();
      await fillForm($, email);
      await $.goTo($(NewUserScreen.permissionKey(Permission.readProject)));
      expect($.isTicked(NewUserScreen.permissionKey(Permission.readProject)), isTrue);
      expect($.canTick(NewUserScreen.permissionKey(Permission.readProject)), isFalse);
      await $.tapOn(NewUserScreen.permissionKey(Permission.approveEntries));
      await send($);
      await $.idOf('users.name.', () => Given.userNamed(manager, 'B'));
      expect(await Given.permissionsOf(manager, email), containsAll(['readProject', 'approveEntries']));
    });

    phoneCase('empty required fields are refused, and the form stays', ($) async {
      await onTheForm($);
      await send($);
      await $.says(NewUserScreen.messageKey, $.words.usersEmailRequired);
      expect($(NewUserScreen.submitKey), findsOneWidget);
    });

    phoneCase('without a network the form says so', ($) async {
      await onTheForm($);
      await fillForm($, newEmail());
      await Pc.cutNetwork();
      await send($);
      await $.says(NewUserScreen.messageKey, $.words.usersNoConnection);
    });

    phoneCase('redix-api #208 R5, D20: whoever adds people but neither grants permissions nor names roles finds the seven ticked and free, every tick past them and the role name gray', ($) async {
      final manager = await Given.manager();
      final adder = await Given.member(manager, permissions: [Permission.seeUsers, Permission.addUsers]);
      await $.fromTheHome(adder, HomeScreen.usersKey(adder.projectId));
      await $.tapOn(UsersScreen.newUserKey);
      await $.reach($(NewUserScreen.nameKey));
      expect($.isEnabled(NewUserScreen.roleNameKey), isFalse);
      await $.goTo($(NewUserScreen.permissionKey(Permission.seeSummary)));
      expect($.isTicked(NewUserScreen.permissionKey(Permission.seeSummary)), isTrue);
      expect($.isEnabled(NewUserScreen.permissionKey(Permission.seeSummary).body), isTrue);
      await $.goTo($(NewUserScreen.permissionKey(Permission.recordEntries)));
      expect($.isEnabled(NewUserScreen.permissionKey(Permission.recordEntries).body), isFalse);
    });

    phoneCase('redix-api #208 R15: the form holds the project\'s permissions under sixteen group headings, each in reach', ($) async {
      await onTheForm($);
      final groups = PermissionGroup.values.where((group) => group != PermissionGroup.everywhere).toList();
      expect(groups, hasLength(16));
      for (final group in groups) {
        await $.goTo($(PermissionTicks.groupKey(group)));
      }
    });
  });
}

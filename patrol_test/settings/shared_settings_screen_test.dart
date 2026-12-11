// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('The Settings screen (UC-009 and UC-010)', () {
    phoneCase('everyone has Switch project and Default project', ($) async {
      final admin = await Given.admin();
      await $.startApp();
      await $.signIn(admin.email);
      await $.reach($(ProjectsScreen.sharedSettingsKey));
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.reach($(SharedSettingsScreen.switchProjectKey));
      expect($(SharedSettingsScreen.defaultProjectKey), findsOneWidget);
      await $.reach($(SharedSettingsScreen.registeredKey));
      await $.picture('settings');
    });

    phoneCase('Switch project reaches the list', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $(HomeScreen.sharedSettingsKey(manager.projectId)).tap();
      await $.tapOn(SharedSettingsScreen.switchProjectKey);
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('Settings shows who is signed in', ($) async {
      final manager = await Given.manager(manager: 'ريم');
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.says(SharedSettingsScreen.whoKey.title, 'ريم');
      await $.says(SharedSettingsScreen.whoKey.subtitle, manager.email);
      await $.picture('my-account');
    });

    phoneCase('redix-api #127 AC-56.1: «بريدي» sends a code to a new address, names it, and a wrong code leaves the email as it was', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      final email = member.email;
      final changed = 'changed-${Given.unique()}@example.com';
      await $.onTheList(member);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.goTo($(SharedSettingsScreen.myEmailKey));
      await $.says(SharedSettingsScreen.myEmailKey.subtitle, email);
      await $.tapOn(SharedSettingsScreen.myEmailKey);
      await $.fill(SharedSettingsScreen.myEmailFieldKey, changed);
      await $(ChangeDialog.saveKey).tap();
      await $.saysContaining(SharedSettingsScreen.myEmailSentToKey, changed);
      await $.picture('my-email');
      await $.fill(SharedSettingsScreen.myEmailCodeKey, await Pc.codeFor(changed) == '0000' ? '1111' : '0000');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.signInCodeWrong);
      await $(ChangeDialog.cancelKey).tap();
      await $.says(SharedSettingsScreen.myEmailKey.subtitle, email);
    });

    phoneCase('redix-api findings row 508: the code that confirms a new email counts down, and once its time is past the line says it has expired and Save grays', ($) async {
      final manager = await Given.manager();
      final changed = 'changed-${Given.unique()}@example.com';
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.tapOn(SharedSettingsScreen.myEmailKey);
      await $.fill(SharedSettingsScreen.myEmailFieldKey, changed);
      await $(ChangeDialog.saveKey).tap();
      await $.reach($(SharedSettingsScreen.myEmailTimerKey));
      expect($(SharedSettingsScreen.myEmailTimerKey).text, isNot($.words.signInCodeExpired));
      expect($.isEnabled(ChangeDialog.saveKey), isTrue);
      await Future<void>.delayed(config.codeLifetime);
      await $.says(SharedSettingsScreen.myEmailTimerKey, $.words.signInCodeExpired);
      expect($.isEnabled(ChangeDialog.saveKey), isFalse);
      await $(ChangeDialog.cancelKey).tap();
      await $.says(SharedSettingsScreen.myEmailKey.subtitle, manager.email);
    });

    phoneCase('redix-api #190 R7: the code mailed to the new address changes the email, which signs in from then on', ($) async {
      final manager = await Given.manager();
      final changed = 'changed-${Given.unique()}@example.com';
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.tapOn(SharedSettingsScreen.myEmailKey);
      await $.fill(SharedSettingsScreen.myEmailFieldKey, changed);
      await $(ChangeDialog.saveKey).tap();
      await $.fill(SharedSettingsScreen.myEmailCodeKey, await Pc.codeFor(changed));
      await $(ChangeDialog.saveKey).tap();
      await $.says(SharedSettingsScreen.myEmailKey.subtitle, changed);
      await $.goTo($(SharedSettingsScreen.signOutKey));
      await $.signOutFromSettings();
      await $.signIn(changed);
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('redix-api #190 R2: «اسمي وجوالي» changes the name and the mobile, and refuses a mobile another account holds', ($) async {
      final manager = await Given.manager();
      final taken = Given.mobile();
      await Given.member(manager, mobile: taken);
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.tapOn(SharedSettingsScreen.myDetailsKey);
      await $.fill(SharedSettingsScreen.myNameKey, 'ريم');
      await $.fill(SharedSettingsScreen.myMobileKey, taken);
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.usersMobileTaken);
      await $.fill(SharedSettingsScreen.myMobileKey, Given.mobile());
      await $(ChangeDialog.saveKey).tap();
      await $.gone($(ChangeDialog.saveKey));
      await $.goUpTo($(SharedSettingsScreen.whoKey.title));
      await $.says(SharedSettingsScreen.whoKey.title, 'ريم');
    });

    phoneCase('redix-api #127 R9: «بريدي» refuses an address another account holds, and asks no code', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      final other = await Given.member(manager);
      await $.onTheList(member);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.tapOn(SharedSettingsScreen.myEmailKey);
      await $.fill(SharedSettingsScreen.myEmailFieldKey, other.email);
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.usersEmailTaken);
      expect($(SharedSettingsScreen.myEmailCodeKey), findsNothing);
    });

    phoneCase('Settings holds no project screen', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $(HomeScreen.sharedSettingsKey(manager.projectId)).tap();
      await $.reach($(SharedSettingsScreen.whoKey));
      for (final key in [HomeScreen.projectInfoKey(manager.projectId), HomeScreen.usersKey(manager.projectId), HomeScreen.paymentMethodsKey(manager.projectId)]) {
        expect($(key), findsNothing);
      }
    });
  });
}

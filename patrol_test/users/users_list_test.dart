// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/users/users_screen.dart';
import 'package:redix/words/language_switch.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('The people of a project (UC-007 and UC-008)', () {
    phoneCase('everyone added shows, each row with the whole menu', ($) async {
      final manager = await Given.manager(project: 'مشروع B', manager: 'ريم');
      final member = await Given.member(manager, name: 'B', mobile: '0533333333');
      await $.fromTheHome(manager, HomeScreen.usersKey(manager.projectId));
      await $.says(UsersScreen.nameKey(member.id), 'B');
      await $.picture('users');
      await $.tapOn(UsersScreen.menuKey(member.id));
      for (final key in [UsersScreen.editKey, UsersScreen.permissionsKey, UsersScreen.disableKey]) {
        await $.reach($(key));
      }
    });

    phoneCase('the people show in Arabic too', ($) async {
      final manager = await Given.manager(project: 'مشروع B', manager: 'ريم');
      await Given.member(manager, name: 'B', mobile: '0544444444');
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.goTo($(LanguageSwitch.arabicKey));
      await $(LanguageSwitch.arabicKey).tap();
      await $.until(() => Directionality.of($.tester.element(find.byKey(SharedSettingsScreen.languageKey))) == TextDirection.rtl);
      await $.tapOn(SharedSettingsScreen.switchProjectKey);
      await $.openProject(manager.projectId);
      await $.tapOn(HomeScreen.usersKey(manager.projectId));
      await $.idOf('users.name.', () => Given.userNamed(manager, 'B'));
      await $.picture('users-arabic');
    });

    phoneCase('only this project\'s people show', ($) async {
      final manager = await Given.manager();
      final other = await Given.member(await Given.manager());
      await $.fromTheHome(manager, HomeScreen.usersKey(manager.projectId));
      await $.idOf('users.name.', () async => manager.id);
      expect($(UsersScreen.nameKey(other.id)), findsNothing);
    });

    phoneCase('a row shows the email alone when there is no mobile', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await $.fromTheHome(manager, HomeScreen.usersKey(manager.projectId));
      await $.says(UsersScreen.detailsKey(member.id), member.email);
    });

    phoneCase('without a network the list says so', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await Pc.cutNetwork();
      await $.tapOn(HomeScreen.usersKey(manager.projectId));
      await $.says(ApiListBody.messageKey, $.words.usersLoadFailed);
    });
  });
}

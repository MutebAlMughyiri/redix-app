// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/notifications/notification_kind.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/words/word_fill.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('The notices by email (UC-077, redix-api #124)', () {
    phoneCase('UC-077 R2: the email choices set in Shared settings are kept, the welcome and an entry waiting on until turned off', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.sharedSettingsKey(manager.projectId));
      await $.goTo($(SharedSettingsScreen.emailsKey));
      await $.says(SharedSettingsScreen.emailsKey.subtitle, $.words.emailsLine.fill(['2']));

      await $.tapOn(SharedSettingsScreen.emailsKey);
      await $.says(SharedSettingsScreen.emailsExplainKey, $.words.emailsExplain);
      await $.says(SharedSettingsScreen.emailKindKey(NotificationKind.entrySubmitted).title, $.words.notificationsEntrySubmitted);
      expect($.tester.widget<SwitchListTile>(find.byKey(SharedSettingsScreen.emailKindKey(NotificationKind.addedToProject))).value, isTrue);
      expect($.tester.widget<SwitchListTile>(find.byKey(SharedSettingsScreen.emailKindKey(NotificationKind.entrySubmitted))).value, isTrue);
      await $.tapOn(SharedSettingsScreen.emailKindKey(NotificationKind.entrySubmitted));
      await $.tapOn(ChangeDialog.saveKey);

      await $.says(SharedSettingsScreen.emailsKey.subtitle, $.words.emailsLine.fill(['1']));
      final mailed = [for (final choice in (await Given.emailChoices(manager))['kinds'] as List<dynamic>) if (choice['byEmail'] as bool) choice['kind']];
      expect(mailed, ['addedToProject']);
    });

    phoneCase('UC-077 R3: the bell welcomes a person added to a project, and tapping it opens the project\'s Home', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      final welcome = (await Given.notifications(member)).firstWhere((notification) => notification['kind'] == 'addedToProject');
      await $.onTheList(member);

      await $(NotificationsBell.buttonKey).tap();
      await $.says(NotificationsScreen.rowKey(welcome['id'] as String).title, $.words.notificationsAddedToProject);
      await $.tapOn(NotificationsScreen.rowKey(welcome['id'] as String));

      await $.reach($(HomeScreen.titleKey));
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/words/word_fill.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/search_steps.dart';
import '../support/steps.dart';

void main() {
  phoneClass("The day's withdrawals notice (UC-076, redix-api #121)", () {
    phoneCase("UC-076 R5: a day's notice opens Entries on the expense kinds entered that day, the person's purchase among them", ($) async {
      final manager = await Given.manager();
      final purchase = await Given.entry(manager, accountId: await Given.account(manager));
      final at = DateTime.now().add(const Duration(seconds: 70));
      final minute = DateTime(at.year, at.month, at.day, at.hour, at.minute);
      await Given.dailyNoticeAt(manager, minute);
      final deadline = minute.add(const Duration(seconds: 30));
      while (DateTime.now().isBefore(deadline) && !(await Given.notifications(manager)).any((notification) => notification['kind'] == 'dayWithdrawals')) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      final told = (await Given.notifications(manager)).firstWhere((notification) => notification['kind'] == 'dayWithdrawals');
      await $.onTheList(manager);

      await $(NotificationsBell.buttonKey).tap();
      await $.says(NotificationsScreen.rowKey(told['id'] as String).title, $.words.notificationsDayWithdrawals);
      await $.tapOn(NotificationsScreen.rowKey(told['id'] as String));

      await $.reach($(EntriesScreen.rowKey(purchase)));
      expect($.filtersIcon, Icons.filter_alt);
      await $.tapOn(SearchIcons.filtersKey);
      final day = formatDate(DateTime.parse(told['day'] as String));
      await $.says(EntriesScreen.enteredOnKey.label, '${$.words.entriesEnteredOn}: $day – $day');
    });

    phoneCase('UC-076 R6: the notice set in Shared settings is kept, its line saying Off once turned off', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.sharedSettingsKey(manager.projectId));
      await $.goTo($(SharedSettingsScreen.dailyNoticeKey));
      await $.says(SharedSettingsScreen.dailyNoticeKey.subtitle, $.words.dailyNoticeLine.fill(['00:00']));

      await $.tapOn(SharedSettingsScreen.dailyNoticeKey);
      await $.says(SharedSettingsScreen.dailyNoticeExplainKey, $.words.dailyNoticeExplain);
      await $.says(SharedSettingsScreen.dailyNoticeAtKey.trailing, '00:00');
      await $.tapOn(SharedSettingsScreen.dailyNoticeOnKey);
      await $.tapOn(ChangeDialog.saveKey);

      await $.says(SharedSettingsScreen.dailyNoticeKey.subtitle, $.words.dailyNoticeOff);
      expect(await Given.dailyNotice(manager), {'isOn': false, 'at': '00:00'});
    });
  });
}

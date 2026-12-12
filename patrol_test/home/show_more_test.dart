// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/config/local_config.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// How many of [entries] the home shows.
int entriesShown(List<String> entries) => entries.where((entry) => find.byKey(EntriesScreen.rowKey(entry)).evaluate().isNotEmpty).length;

/// Chooses [count] as the number of entries shown at a time, in Settings opened from the home of [projectId], and comes back to the home. The open
/// menu builds only the choices near what its screen shows, and on the HUAWEI it stands above or below [count], so once it has opened it is dragged on
/// until [count] is built, then brought to it, whichever way that is.
Future<void> chooseEntriesShown(PatrolIntegrationTester $, String projectId, int count) async {
  await $.tapOn(HomeScreen.sharedSettingsKey(projectId));
  await $.tapOn(SharedSettingsScreen.entriesShownChoiceKey);
  await $.pumpAndSettle();
  final option = find.byKey(SharedSettingsScreen.entriesShownOptionKey(count));
  final menu = find.ancestor(of: find.byType(DropdownMenuItem<int>).first, matching: find.byType(Scrollable)).first;
  for (var drag = 0; drag < 10 && option.evaluate().isEmpty; drag++) {
    await $.tester.drag(menu, const Offset(0, -200));
    await $.pumpAndSettle();
  }
  await $.tester.ensureVisible(option);
  await $.pumpAndSettle();
  await $.tester.tap(option);
  await $.pumpAndSettle();
  await $.back();
  await $.reach($(HomeScreen.titleKey));
}

void main() {
  phoneClass('Show more on the home (redix-app #105)', () {
    phoneCase('R2, R5: the home shows the newest five, each Show more five more, and Show more goes once none is left', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 7; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(HomeScreen.moreEntriesKey(manager.projectId)));
      expect(entriesShown(entries), 5);

      await $.tapOn(HomeScreen.moreEntriesKey(manager.projectId));
      await $.reach($(EntriesScreen.rowKey(entries.first)));

      expect(entriesShown(entries), 7);
      expect($(HomeScreen.moreEntriesKey(manager.projectId)), findsNothing);
    });

    phoneCase('R1, R4: a count chosen in Settings is how many the home shows on coming back, and it is kept', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 7; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(HomeScreen.moreEntriesKey(manager.projectId)));

      await chooseEntriesShown($, manager.projectId, 6);
      await $.reach($(HomeScreen.moreEntriesKey(manager.projectId)));
      expect(entriesShown(entries), 6);

      await chooseEntriesShown($, manager.projectId, 5);
      expect(entriesShown(entries), 5);
    });

    phoneCase('redix-api #212 R8: a list read past the API\'s pageMost comes back to the most, and Show more stays for the older entries left out', ($) async {
      await config.refresh();
      final shown = LocalConfig.entriesShownChoices.last;
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final oldestFirst = [for (var entry = 0; entry <= config.pageMost; entry++) await Given.entry(manager, accountId: account)];
      await $.onTheHome(manager);
      await chooseEntriesShown($, manager.projectId, shown);
      for (var page = 1; page <= config.pageMost ~/ shown; page++) {
        await $.goTo($(HomeScreen.moreEntriesKey(manager.projectId)));
        await $.tapOn(HomeScreen.moreEntriesKey(manager.projectId));
      }
      await $.goTo($(EntriesScreen.rowKey(oldestFirst.first)));
      expect($(HomeScreen.moreEntriesKey(manager.projectId)), findsNothing);

      await chooseEntriesShown($, manager.projectId, shown);
      await $.goTo($(HomeScreen.moreEntriesKey(manager.projectId)));
      expect($(EntriesScreen.rowKey(oldestFirst.first)), findsNothing);
      await $.tapOn(HomeScreen.moreEntriesKey(manager.projectId));
      await $.reach($(EntriesScreen.rowKey(oldestFirst.first)));
      expect($(HomeScreen.moreEntriesKey(manager.projectId)), findsNothing);
    });
  });
}

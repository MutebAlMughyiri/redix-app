// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/config/local_config.dart';
import 'package:redix/entries/entries_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// How many of [entries] the home shows.
int entriesShown(List<String> entries) => entries.where((entry) => find.byKey(EntriesScreen.rowKey(entry)).evaluate().isNotEmpty).length;

void main() {
  phoneClass('The newest entries on the home (redix-app #105)', () {
    phoneCase('R2, R5, redix-api #235 R5: the home shows the newest five, and scrolling to the end reads five more until none is left', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 7; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      expect(entriesShown(entries), 5);

      await $.goTo($(EntriesScreen.rowKey(entries.first)));

      expect(entriesShown(entries), 7);
    });

    phoneCase('R1, R4: a count chosen in Settings is how many the home shows on coming back, and it is kept', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 7; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));

      await $.chooseEntriesShown(manager.projectId, 6);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      expect(entriesShown(entries), 6);

      await $.chooseEntriesShown(manager.projectId, 5);
      expect(entriesShown(entries), 5);
    });

    phoneCase('redix-api #212 R8, #235 R5: a list read past the API\'s pageMost comes back to the most, and the older entries left out read as the person scrolls', ($) async {
      await config.refresh();
      final shown = LocalConfig.entriesShownChoices.last;
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final oldestFirst = [for (var entry = 0; entry <= config.pageMost; entry++) await Given.entry(manager, accountId: account)];
      await $.onTheHome(manager);
      await $.chooseEntriesShown(manager.projectId, shown);
      await $.goTo($(EntriesScreen.rowKey(oldestFirst.first)));

      await $.pullDown();
      expect($(EntriesScreen.rowKey(oldestFirst.first)), findsNothing);
      await $.goTo($(EntriesScreen.rowKey(oldestFirst.first)));
      expect($(EntriesScreen.rowKey(oldestFirst.first)), findsOneWidget);
    });
  });
}

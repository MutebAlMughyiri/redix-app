// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// How many of [entries] the home shows.
int entriesShown(List<String> entries) => entries.where((entry) => find.byKey(EntriesScreen.rowKey(entry)).evaluate().isNotEmpty).length;

/// Taps Show more under the home's entries of the project [projectId] until [entry] shows, each tap once the page before it has come.
Future<void> showMoreUntil(PatrolIntegrationTester $, String projectId, String entry) async {
  final more = HomeScreen.moreEntriesKey(projectId);
  for (var page = 0; page < 10 && find.byKey(EntriesScreen.rowKey(entry)).evaluate().isEmpty; page++) {
    await $.tapOn(more);
    await $.until(() => find.byKey(EntriesScreen.rowKey(entry)).evaluate().isNotEmpty || find.byKey(more).evaluate().isNotEmpty);
  }
  await $.reach($(EntriesScreen.rowKey(entry)));
}

void main() {
  phoneClass('The newest entries on the home (redix-app #105)', () {
    phoneCase('R2, R5, redix-api #235 R11, the owner 31 Dec 2026: a new user\'s home shows the newest ten, and Show more reads ten more until none is left', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 12; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      expect(entriesShown(entries), 10);

      await showMoreUntil($, manager.projectId, entries.first);

      expect(entriesShown(entries), 12);
      expect($(HomeScreen.moreEntriesKey(manager.projectId)), findsNothing);
    });

    phoneCase('the owner 31 Dec 2026: scrolling the home down to its Project settings reads no more entries, and Show more stays under them', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 12; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      await Pc.markCalls();

      await $.goTo($(HomeScreen.cardKey(manager.projectId)));

      expect(await Pc.callsOf(manager.id), isNot(contains('GET /projects/{id}/entries')));
      expect(entriesShown(entries), 10);
      expect($(HomeScreen.moreEntriesKey(manager.projectId)), findsOneWidget);
    });

    phoneCase('R4, redix-api #235 R9: a number of rows kept in Settings is how many the home shows on coming back', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 7; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));

      await $.keepNumberOfRows(manager.projectId, 6);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      expect(entriesShown(entries), 6);

      await $.keepNumberOfRows(manager.projectId, 5);
      expect(entriesShown(entries), 5);
    });

    phoneCase('redix-api #212 R8, the owner 31 Dec 2026: a list read past the API\'s pageMost comes back to the most, and Show more reads the older entries left out', ($) async {
      await config.refresh();
      const shown = 20;
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final oldestFirst = [for (var entry = 0; entry <= config.pageMost; entry++) await Given.entry(manager, accountId: account)];
      await $.onTheHome(manager);
      await $.keepNumberOfRows(manager.projectId, shown);
      await showMoreUntil($, manager.projectId, oldestFirst.first);

      await $.pullDown();
      expect($(EntriesScreen.rowKey(oldestFirst.first)), findsNothing);
      await showMoreUntil($, manager.projectId, oldestFirst.first);
      expect($(EntriesScreen.rowKey(oldestFirst.first)), findsOneWidget);
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// redix-app #105: the home shows the newest entries as many at a time as the person's number of rows (redix-api #235 R9), and reads as many again from Show more
/// under them, never as the home scrolls (the owner, 31 Dec 2026).
void main() {
  /// The home of a project holding [entries] entries, for a person whose number of rows is [numberOfRows].
  Future<FakeApi> openHome(WidgetTester tester, int entries, {int numberOfRows = 10}) async {
    final api = FakeApi()..addProject('مشروع A');
    api.numberOfRows = numberOfRows;
    for (var entry = 0; entry < entries; entry++) {
      api.addEntry();
    }
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
    return api;
  }

  /// How many of the entries [api] holds the home shows.
  int shown(WidgetTester tester, FakeApi api) => api.entryRows.where((entry) => find.byKey(EntriesScreen.rowKey(entry['id']! as String)).evaluate().isNotEmpty).length;

  /// Taps Show more under the home's entries.
  Future<void> showMore(WidgetTester tester, FakeApi api) => scrollAndTap(tester, api, HomeScreen.moreEntriesKey('project-0'));

  /// Keeps [number] as the person's number of rows, in Settings › Number of rows.
  Future<void> keepNumberOfRows(WidgetTester tester, FakeApi api, int number) async {
    await scrollAndTap(tester, api, SharedSettingsScreen.numberOfRowsKey);
    await tester.enterText(find.byKey(SharedSettingsScreen.numberOfRowsFieldKey), '$number');
    await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
  }

  testWidgets('R2, R3, redix-api #235 R11: a new user\'s home shows the newest 10, and reads only those, never the whole list', (tester) async {
    final api = await openHome(tester, 12);

    expect(shown(tester, api), 10);
    expect(api.entryReads, everyElement(10));
  });

  testWidgets('R2, R3, redix-api #235 R9: the home shows the newest as many as the person\'s number of rows, and reads only those', (tester) async {
    final api = await openHome(tester, 12, numberOfRows: 7);

    expect(shown(tester, api), 7);
    expect(find.byKey(EntriesScreen.rowKey('entry-11')), findsOneWidget);
    expect(find.byKey(EntriesScreen.rowKey('entry-4')), findsNothing);
    expect(api.entryReads, everyElement(7));
  });

  testWidgets('R2, R5, redix-api findings row 383, the owner 31 Dec 2026: Show more adds as many again, reading only the page after the last entry shown, and is gone once no older entry is left', (tester) async {
    final api = await openHome(tester, 12, numberOfRows: 5);

    await showMore(tester, api);
    await showMore(tester, api);

    expect(shown(tester, api), 12);
    expect(api.entryReads, [5, 5, 5]);
    expect([for (final query in api.entryQueries) query['before']], [null, ['entry-7'], ['entry-2']]);
    expect(find.byKey(HomeScreen.moreEntriesKey('project-0')), findsNothing);
  });

  testWidgets('the owner 31 Dec 2026: scrolling the home to its end reads no next page, so Show more stays under the entries and the Project settings under them', (tester) async {
    final api = await openHome(tester, 12, numberOfRows: 5);

    await scrollToEnd(tester, api);

    expect(shown(tester, api), 5);
    expect(api.entryReads, [5]);
    expect(find.byKey(HomeScreen.moreEntriesKey('project-0')), findsOneWidget);
    expect(find.byKey(HomeScreen.cardKey('project-0')), findsOneWidget);
  });

  testWidgets('R4, redix-api #235 R9: coming back to the home keeps what showed, at the number of rows kept meanwhile in Settings', (tester) async {
    final api = await openHome(tester, 30, numberOfRows: 5);
    await showMore(tester, api);
    expect(shown(tester, api), 10);

    await openSettings(tester, api);
    await keepNumberOfRows(tester, api, 8);
    await act(tester, api, () => tester.pageBack());

    expect(shown(tester, api), 16);
    expect(api.entryReads.last, 16);
  });

  testWidgets('redix-app #122 R10, redix-api #235 R9: a number of rows kept in Settings is read once, on the way back to the home', (tester) async {
    final api = await openHome(tester, 8);
    await openSettings(tester, api);
    final readsBefore = api.entryReads.length;

    await keepNumberOfRows(tester, api, 7);
    await act(tester, api, () => tester.pageBack());

    expect(shown(tester, api), 7);
    expect(api.entryReads.sublist(readsBefore), [7]);
  });

  testWidgets('R4, redix-api #235 R5: a next page that cannot be read says so with Retry under what showed, which stays, and Retry reads it', (tester) async {
    final api = await openHome(tester, 12, numberOfRows: 5);
    api.online = false;

    await showMore(tester, api);

    expect(find.byKey(ApiListBody.retryKey), findsOneWidget);
    expect(shown(tester, api), 5);

    api.online = true;
    await tester.ensureVisible(find.byKey(ApiListBody.retryKey));
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));

    expect(shown(tester, api), 10);
  });

  testWidgets('R4: an entry opened from the home says where it stands now, though the Entries screen read every entry before it changed', (tester) async {
    final api = await openHome(tester, 1);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
    api.entryRows.single['status'] = 'approved';
    await act(tester, api, () => tester.pageBack());

    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0'))));

    expect(tester.widget<Text>(find.byKey(AddEntryKeys.statusKey)).data, 'en entries.approved');
  });

  testWidgets('R4, redix-app #104, #122 R8: back on the Entries screen from an entry, it reads its page again only when something was changed there', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    api.addEntry(status: 'approved');
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0'))));
    final readsBefore = api.entryReads.length;
    await act(tester, api, () => tester.pageBack());

    expect(api.entryReads.sublist(readsBefore), isEmpty);

    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0'))));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));

    expect(api.entryReads.sublist(readsBefore), [10]);
  });
}

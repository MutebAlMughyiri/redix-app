// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// How many of [calls] are [call].
int timesOf(List<String> calls, String call) => calls.where((made) => made == call).length;

/// The reads among [calls], in order.
List<String> readsIn(List<String> calls) => calls.where((call) => call.startsWith('GET ')).toList();

/// Signs [person] in and stands on their project's home with its details folded, once the sync the home starts without waiting for it has been answered, so the
/// calls a case counts from here are its own: a late sync was once counted among R3's.
Future<void> onAFoldedHome(PatrolIntegrationTester $, Person person) async {
  await Pc.markCalls();
  await $.onTheHome(person);
  await $.tapOn(HomeScreen.collapseKey);
  await $.gone($(SummaryCard.cardKey));
  var calls = <String>[];
  for (var tries = 0; tries < 30 && !calls.contains('GET /projects/{id}/sync'); tries++) {
    calls = await Pc.callsOf(person.id);
  }
}

void main() {
  phoneClass('API calls: each screen reads only what it shows (redix-app #122)', () {
    phoneCase('R1, R6: a folded home opened from the project list reads its accounts, its entries, the sync and the bell, and nothing else', ($) async {
      final manager = await Given.manager();
      await onAFoldedHome($, manager);
      await $.back();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      await Pc.markCalls();
      await $.openProject(manager.projectId);
      await $.reach($(HomeScreen.entriesHeadingKey(manager.projectId)));
      final calls = await Pc.callsOf(manager.id);
      expect(calls..sort(), ['GET /notifications/unread', 'GET /projects/{id}/accounts/offered', 'GET /projects/{id}/entries', 'GET /projects/{id}/sync']);
    });

    phoneCase('R3: showing the details reads the summary and what waits then, once each, and its figures show', ($) async {
      final manager = await Given.manager();
      await onAFoldedHome($, manager);
      await Pc.markCalls();
      await $.tapOn(HomeScreen.collapseKey);
      await $.says(SummaryCard.expensesKey, '0.00');
      expect((await Pc.callsOf(manager.id))..sort(), ['GET /projects/{id}/summary', 'GET /projects/{id}/waiting']);
    });

    phoneCase('R8: opening the reports and coming back reads nothing again', ($) async {
      final manager = await Given.manager();
      await $.fromTheHome(manager, HomeScreen.reportsKey(manager.projectId));
      await $.reach($(ReportsScreen.issueKey));
      await Pc.markCalls();
      await $.back();
      await $.reach($(SummaryCard.expensesKey));
      expect(await Pc.callsOf(manager.id), isEmpty);
    });

    phoneCase('R4, R8: a purchase sent from a folded home reads the projects, the entries and the accounts once each on coming back, and leads its entries', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final table = await Given.firstPurchaseTable(manager);
      await onAFoldedHome($, manager);
      await $.tapOn(HomeScreen.addEntryKey(manager.projectId));
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(manager);
      await $.fillAmount('250');
      await $.choosePayment(manager, account);
      await Pc.markCalls();
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      final calls = await Pc.callsOf(manager.id);
      await $.idOf('entries.row.', () => Given.entryOf(manager, 250));
      expect(readsIn(calls)..sort(), ['GET /projects', 'GET /projects/{id}/accounts/offered', 'GET /projects/{id}/entries']);
    });

    phoneCase('R7: an entry removed and brought back on a folded home reads no summary and no list of the Entries screen, never opened', ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager);
      await Given.entriesApproved(manager, [entry]);
      await Given.ticked(manager, [Permission.removeApprovedEntries, Permission.restoreEntries], by: manager);
      await onAFoldedHome($, manager);
      await $.tapOn(EntriesScreen.rowKey(entry));
      await $.tapOn(AddEntryKeys.removeKey);
      await $.tapOn(AddEntryKeys.removeKey.confirm);
      await $.messageShows('swipe.removed');
      await $.gone($(EntriesScreen.rowKey(entry)));
      await Pc.markCalls();
      await $.tapOn(messageKeyOf('swipe.removed').icon);
      await $.reach($(EntriesScreen.rowKey(entry)));
      final calls = await Pc.callsOf(manager.id);
      expect((timesOf(calls, 'GET /projects/{id}/summary'), timesOf(calls, 'GET /projects/{id}/entries')), (0, 1));
    });

    phoneCase('R9: the table sheet opened twice reads the tables once, and History opened from Accounts reads only its lines', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      await $.onTheHome(manager);
      await Pc.markCalls();
      await $.tapOn(HomeScreen.addEntryKey(manager.projectId));
      for (var opening = 0; opening < 2; opening++) {
        await $.tapOn(AddEntryKeys.tableKey);
        await $(TablePicker.optionKey(table.tableId)).waitUntilExists();
        await $.back();
      }
      expect(timesOf(await Pc.callsOf(manager.id), 'GET /projects/{id}/entry-tables'), 1);
      await $.back();
      await $.tapOn(HomeScreen.accountsKey(manager.projectId));
      await $.reach($(AccountsScreen.historyKey));
      await Pc.markCalls();
      await $.tapOn(AccountsScreen.historyKey);
      await $.reach($(SearchIcons.searchKey));
      expect(await Pc.callsOf(manager.id), ['GET /projects/{id}/accounts/history']);
    });

    phoneCase('R10, redix-api #235 R9: a number of rows of seven kept in Settings shows on coming back, read once', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final entries = [for (var entry = 1; entry <= 8; entry++) await Given.entry(manager, amount: entry, accountId: account)];
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      await Pc.markCalls();
      await $.keepNumberOfRows(manager.projectId, 7);
      await $.reach($(EntriesScreen.rowKey(entries.last)));
      expect(entries.where((entry) => $(EntriesScreen.rowKey(entry)).exists).length, 7);
      expect(timesOf(await Pc.callsOf(manager.id), 'GET /projects/{id}/entries'), 1);
    });
  });
}

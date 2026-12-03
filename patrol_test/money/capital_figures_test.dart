// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/summary.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/money_steps.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// Opens the report of رأس المال from the home showing now.
Future<void> openCapital(PatrolIntegrationTester $, Person person) async {
  await $.tapOn(HomeScreen.itemReportsKey(person.projectId, SummarySide.revenue));
  await $.tapOn(ItemReportsScreen.itemKey(await Given.itemNamed(person, 'رأس المال')));
}

/// Signs [person] in and opens the report of رأس المال, each table's share in it.
Future<void> onCapital(PatrolIntegrationTester $, Person person) async {
  await Given.percentagesShown(person, await Given.itemNamed(person, 'رأس المال'));
  await $.onTheHome(person);
  await openCapital($, person);
}

/// Back on the home from the report of رأس المال.
Future<void> backHome(PatrolIntegrationTester $) async {
  await $.back();
  await $.back();
}

/// Money of the table [table] of رأس المال, approved.
Future<String> approvedMoney(Person manager, String table, num amount, {bool withdrawal = false, String accountId = ''}) async {
  final entry = await Given.capitalMoney(manager, table, amount: amount, withdrawal: withdrawal, accountId: accountId);
  await Given.entriesApproved(manager, [entry]);
  return entry;
}

void main() {
  phoneClass('رأس المال in the figures (BR-05 and BR-06)', () {
    phoneCase('BR-06: a contribution entered on the phone waits and moves nothing, and approving it raises its table, the revenue, the surplus and the account', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fill(AddEntryScreen.amountKey, '5000');
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      await $.revenueWaiting(1, '5,000.00');
      await $.homeFigures(surplus: '0.00', revenue: '0.00', expenses: '0.00');
      await $.approveOnThePhone(manager, (await Given.waitingIds(manager)).single);
      await $.homeFigures(surplus: '5,000.00', revenue: '5,000.00', expenses: '0.00');
      await openCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '5,000.00 ${$.words.accountsRiyal}');
      await $.says(ItemReportScreen.tableTotalKey(table), '5,000.00');
      await backHome($);
      await $.accountStands(manager, account, '5,000.00');
    });

    phoneCase('BR-05: a withdrawal lowers its table, the revenue, the surplus and the account', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await approvedMoney(manager, table, 1000, accountId: account);
      await approvedMoney(manager, table, 300, withdrawal: true, accountId: account);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '700.00 ${$.words.accountsRiyal}');
      await $.says(ItemReportScreen.tableTotalKey(table), '700.00');
      await backHome($);
      await $.homeFigures(surplus: '700.00', revenue: '700.00', expenses: '0.00');
      await $.accountStands(manager, account, '700.00');
    });

    phoneCase('BR-10: money waiting leaves its table\'s total alone', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.capitalMoney(manager, table, amount: 500);
      await onCapital($, manager);
      await $.says(ItemReportScreen.tableTotalKey(table), '1,000.00');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '1,000.00', expenses: '0.00');
      await $.revenueWaiting(1, '500.00');
    });

    phoneCase('a withdrawal waiting shows as less revenue waiting', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.capitalMoney(manager, table, amount: 700, withdrawal: true);
      await $.onTheHome(manager);
      await $.homeFigures(surplus: '1,000.00', revenue: '1,000.00', expenses: '0.00');
      await $.revenueWaiting(1, '(700.00)');
    });

    phoneCase('BR-10: rejected money counts nowhere', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.entryRejected(manager, await Given.capitalMoney(manager, table, amount: 500));
      await onCapital($, manager);
      await $.says(ItemReportScreen.tableTotalKey(table), '1,000.00');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '1,000.00', expenses: '0.00');
      await $.nothingWaits();
    });

    phoneCase('AC-50.1: a removed withdrawal puts its table, the surplus and the account back', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await approvedMoney(manager, table, 1000, accountId: account);
      await Given.entryRemoved(manager, await approvedMoney(manager, table, 300, withdrawal: true, accountId: account));
      await onCapital($, manager);
      await $.says(ItemReportScreen.tableTotalKey(table), '1,000.00');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '1,000.00', expenses: '0.00');
      await $.accountStands(manager, account, '1,000.00');
    });

    phoneCase('redix-api #193 R37, D34: each table\'s share is its total over the sheet\'s, with two decimals', ($) async {
      final manager = await Given.manager();
      final first = await Given.capitalTable(manager, 'C');
      final second = await Given.capitalTable(manager, 'B');
      await approvedMoney(manager, first, 1000);
      await approvedMoney(manager, second, 3000);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '4,000.00 ${$.words.accountsRiyal}');
      await $.saysContaining(ItemReportScreen.tableShareKey(first), '25.00%');
      await $.saysContaining(ItemReportScreen.tableShareKey(second), '75.00%');
    });

    phoneCase('redix-api #193 R36: a withdrawal changes every table\'s share', ($) async {
      final manager = await Given.manager();
      final first = await Given.capitalTable(manager, 'C');
      final second = await Given.capitalTable(manager, 'B');
      await approvedMoney(manager, first, 1000);
      await approvedMoney(manager, second, 3000);
      await approvedMoney(manager, second, 1000, withdrawal: true);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '3,000.00 ${$.words.accountsRiyal}');
      await $.saysContaining(ItemReportScreen.tableShareKey(first), '33.33%');
      await $.saysContaining(ItemReportScreen.tableShareKey(second), '66.67%');
    });
  });
}

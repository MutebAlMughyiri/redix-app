// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/money_steps.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// Opens the report of the built-in item [name], رأس المال unless named, from its Project settings button on the home showing now (redix-api #226 A2).
Future<void> openCapital(PatrolIntegrationTester $, Person person, {String name = 'رأس المال'}) async {
  await $.tapOn(HomeScreen.builtInKey(person.projectId, await Given.itemNamed(person, name)));
}

/// Signs [person] in and opens the report of رأس المال, each table's share in it.
Future<void> onCapital(PatrolIntegrationTester $, Person person) async {
  await $.onTheHome(person);
  await openCapital($, person);
}

/// Back on the home from the report of رأس المال.
Future<void> backHome(PatrolIntegrationTester $) => $.back();

/// Money of the table [table] of رأس المال, approved.
Future<String> approvedMoney(Person manager, String table, num amount, {bool withdrawal = false, String accountId = ''}) async {
  final entry = await Given.capitalMoney(manager, table, amount: amount, withdrawal: withdrawal, accountId: accountId);
  await Given.entriesApproved(manager, [entry]);
  return entry;
}

void main() {
  phoneClass('رأس المال in the figures (BR-05 and BR-06)', () {
    phoneCase('BR-06, redix-api #226 A3: a contribution entered on the phone waits and moves nothing, and approving it raises its table, the capital, the surplus and the account, never the revenue', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fillAmount('5000');
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      await $.partnersWaiting(1, '5,000.00');
      await $.homeFigures(surplus: '0.00', revenue: '0.00', expenses: '0.00');
      await $.approveOnThePhone(manager, (await Given.waitingIds(manager)).single);
      await $.homeFigures(surplus: '5,000.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '5,000.00');
      await openCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '5,000.00 ${$.words.accountsRiyal}');
      await backHome($);
      await $.accountStands(manager, account, '5,000.00');
    });

    phoneCase('BR-05: a withdrawal lowers its table, the capital, the surplus and the account', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await approvedMoney(manager, table, 1000, accountId: account);
      await approvedMoney(manager, table, 300, withdrawal: true, accountId: account);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '700.00 ${$.words.accountsRiyal}');
      await backHome($);
      await $.homeFigures(surplus: '700.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '700.00');
      await $.accountStands(manager, account, '700.00');
    });

    phoneCase('BR-10: money waiting leaves its table\'s total alone', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.capitalMoney(manager, table, amount: 500);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '1,000.00 ${$.words.accountsRiyal}');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '1,000.00');
      await $.partnersWaiting(1, '500.00');
    });

    phoneCase("redix-api #226 A10: a withdrawal waiting shows as less of the partners' equity waiting", ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.capitalMoney(manager, table, amount: 700, withdrawal: true);
      await $.onTheHome(manager);
      await $.homeFigures(surplus: '1,000.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '1,000.00');
      await $.partnersWaiting(1, '(700.00)');
    });

    phoneCase('BR-10: rejected money counts nowhere', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await approvedMoney(manager, table, 1000);
      await Given.entryRejected(manager, await Given.capitalMoney(manager, table, amount: 500));
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '1,000.00 ${$.words.accountsRiyal}');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '1,000.00');
      await $.nothingWaits();
    });

    phoneCase('AC-50.1: a removed withdrawal puts its table, the surplus and the account back', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await approvedMoney(manager, table, 1000, accountId: account);
      await Given.entryRemoved(manager, await approvedMoney(manager, table, 300, withdrawal: true, accountId: account));
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '1,000.00 ${$.words.accountsRiyal}');
      await backHome($);
      await $.homeFigures(surplus: '1,000.00', revenue: '0.00', expenses: '0.00');
      await $.partnersFigures(capital: '1,000.00');
      await $.accountStands(manager, account, '1,000.00');
    });

    phoneCase('redix-api #193 R37, #226 D14: each table\'s share is its total over the sheet\'s, with ten decimals', ($) async {
      final manager = await Given.manager();
      final first = await Given.capitalTable(manager, 'C');
      final second = await Given.capitalTable(manager, 'B');
      await approvedMoney(manager, first, 1000);
      await approvedMoney(manager, second, 3000);
      await onCapital($, manager);
      await $.says(ItemReportScreen.totalKey, '4,000.00 ${$.words.accountsRiyal}');
      await $.saysContaining(ItemReportScreen.tableShareKey(first), '25.0000000000%');
      await $.saysContaining(ItemReportScreen.tableShareKey(second), '75.0000000000%');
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
      await $.saysContaining(ItemReportScreen.tableShareKey(first), '33.3333333333%');
      await $.saysContaining(ItemReportScreen.tableShareKey(second), '66.6666666667%');
    });

    phoneCase("redix-api #226 A13: a partner's table in توزيعات الأرباح shows their capital, their share of the whole capital, what is due and what remains", ($) async {
      final manager = await Given.manager();
      final first = await Given.capitalTable(manager, 'C');
      final second = await Given.capitalTable(manager, 'B');
      final account = await Given.account(manager);
      await approvedMoney(manager, first, 1000, accountId: account);
      await approvedMoney(manager, second, 3000, accountId: account);
      final distribution = await Given.distributionTable(manager, 'C', first);
      await Given.entriesApproved(manager, [await Given.distributionMoney(manager, distribution, account, amount: 400)]);
      await $.onTheHome(manager);
      await $.partnersFigures(capital: '4,000.00', distributions: '(400.00)');
      await openCapital($, manager, name: 'توزيعات الأرباح');
      await $.says(ItemReportScreen.partnerKey(distribution, 'capital'), '1,000.00');
      await $.says(ItemReportScreen.partnerKey(distribution, 'share'), '25.0000000000%');
      await $.says(ItemReportScreen.partnerKey(distribution, 'due'), '1,000.00');
      await $.says(ItemReportScreen.partnerKey(distribution, 'remaining'), '600.00');
      expect($(ItemReportScreen.overdrawnKey(distribution)), findsNothing);
    });

    phoneCase('redix-api #226 A7, D3: a partner who took more than is due shows below zero with the alert, and the withdrawal saves', ($) async {
      final manager = await Given.manager();
      final capital = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await approvedMoney(manager, capital, 1000, accountId: account);
      final distribution = await Given.distributionTable(manager, 'C', capital);
      await Given.entriesApproved(manager, [await Given.distributionMoney(manager, distribution, account, amount: 1500)]);
      await $.onTheHome(manager);
      await openCapital($, manager, name: 'توزيعات الأرباح');
      await $.says(ItemReportScreen.partnerKey(distribution, 'remaining'), '(500.00)');
      await $.says(ItemReportScreen.overdrawnKey(distribution), $.words.reportsOverdrawn);
    });
  });
}

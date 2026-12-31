// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/summary_side.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/report_file_kind.dart';
import 'package:redix/reports/file_handling.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/steps.dart';

/// Signs [person] in and opens المصروفات, or the [side] given (the owner, 12 Nov 2026: two screens).
Future<void> onReports(PatrolIntegrationTester $, Person person, {SummarySide side = SummarySide.expenses}) async {
  await $.fromTheHome(person, HomeScreen.itemReportsKey(person.projectId, side));
  await $.reach($(SearchIcons.searchKey));
}

/// Opens the category [name] and answers its id.
Future<String> openCategory(PatrolIntegrationTester $, Person person, String name) async {
  final id = await $.idOf('itemReports.category.', () => Given.categoryNamed(person, name));
  await $.tapOn(ItemReportsScreen.categoryKey(id));
  await $.pumpAndSettle();
  return id;
}

void main() {
  phoneClass('الإيرادات والمصروفات (UC-049 and UC-053)', () {
    phoneCase('the owner, 12 Nov 2026: المصروفات and الإيرادات are two buttons, each opening its own side with no switch', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      await Given.entriesApproved(manager, [await Given.entry(manager, accountId: account), await Given.revenue(manager, accountId: account)]);
      final table = await Given.firstPurchaseTable(manager);
      await onReports($, manager);
      final expenses = await $.idOf('itemReports.category.', () => Given.categoryNamed(manager, table.category));
      expect($(ItemReportsScreen.categoryKey(await Given.categoryNamed(manager, 'استرجاع ضرائب'))), findsNothing);
      await $.back();
      await $.tapOn(HomeScreen.itemReportsKey(manager.projectId, SummarySide.revenue));
      await $.idOf('itemReports.category.', () => Given.categoryNamed(manager, 'استرجاع ضرائب'));
      expect($(ItemReportsScreen.categoryKey(expenses)), findsNothing);
    });

    phoneCase('a category opens to its items with their totals, and an item opens its report', ($) async {
      final manager = await Given.manager();
      await Given.entriesApproved(manager, [await Given.entry(manager, amount: 150)]);
      final table = await Given.firstPurchaseTable(manager);
      await onReports($, manager);
      await openCategory($, manager, table.category);
      await $.says(ItemReportsScreen.itemKey(table.itemId).trailing, '150.00');
      await $.tapOn(ItemReportsScreen.itemKey(table.itemId));
      await $.says(ItemReportScreen.totalKey, '150.00 ${$.words.accountsRiyal}');
    });

    phoneCase('AC-30.1, redix-api #193 R32: an item report shows its total and each of its tables, a contract\'s with what remains', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      final table = await Given.table(manager, contract.itemId, 'الجلاي');
      final account = await Given.account(manager);
      await Given.entriesApproved(manager, [await Given.entry(manager, amount: 50, accountId: account, itemId: contract.itemId, tableId: table), await Given.contractorPayment(manager, contract, amount: 400, accountId: account)]);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.itemReportsKey(manager.projectId, SummarySide.expenses));
      final categories = await Given.categoryOf(manager, contract.itemId);
      await openCategory($, manager, categories);
      await $.tapOn(ItemReportsScreen.itemKey(contract.itemId));
      await $.reach($(ItemReportScreen.tableKey(table)));
      await $.goTo($(ItemReportScreen.tableKey(contract.id)));
      await $.says(ItemReportScreen.tableKey(contract.id).title, contract.name);
      await $.saysContaining(ItemReportScreen.contractKey(contract.id), '600.00');
    });

    phoneCase('UC-050, the owner 8 Dec 2026: a sheet of one table shows its entries at once, and its category is named only beside other sheets', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'التبليط');
      final item = await Given.item(manager, category, 'بلاط المداخل');
      final table = await Given.tableNamed(manager, item, 'بلاط المداخل');
      await Given.entriesApproved(manager, [await Given.entry(manager, itemId: item, tableId: table)]);
      await onReports($, manager);
      await openCategory($, manager, 'التبليط');
      await $.tapOn(ItemReportsScreen.itemKey(item));
      await $.reach($(ItemReportScreen.rowsKey(table)));
      expect($(ItemReportScreen.tableKey(table)), findsNothing);
      await $.says(ScreenTitle.subjectKey, manager.projectName);
      await $.picture('item-of-one-table');

      await Given.item(manager, category, 'بلاط الدرج');
      final second = await Given.table(manager, item, 'الواجهة');
      await Given.entriesApproved(manager, [await Given.entry(manager, itemId: item, tableId: second)]);
      await $.back();
      await $.tapOn(ItemReportsScreen.itemKey(item));
      await $.reach($(ItemReportScreen.tableKey(table)));
      await $.says(ScreenTitle.subjectKey, 'التبليط');
    });

    phoneCase('redix-api #193 R33, #226 A2: رأس المال is built in, opened from its own button and never among the revenue, and its report holds a table per partner', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await Given.entriesApproved(manager, [await Given.capitalMoney(manager, table, amount: 500)]);
      final capital = await Given.itemNamed(manager, 'رأس المال');
      await onReports($, manager, side: SummarySide.revenue);
      expect($(ItemReportsScreen.itemKey(capital)), findsNothing);
      await $.back();
      await $.tapOn(HomeScreen.builtInKey(manager.projectId, capital));
      await $.reach($(ItemReportScreen.rowsKey(table)));
    });

    phoneCase('AC-33.1: an item report hands on its PDF', ($) async {
      final manager = await Given.manager();
      await Given.entriesApproved(manager, [await Given.entry(manager)]);
      final table = await Given.firstPurchaseTable(manager);
      await onReports($, manager);
      await openCategory($, manager, table.category);
      await $.tapOn(ItemReportsScreen.itemKey(table.itemId));
      await $.goTo($(ReportFileButtons.buttonKey(table.itemName, ReportFileKind.pdf)));
      await $.tapOn(ReportFileButtons.buttonKey(table.itemName, ReportFileKind.pdf));
      await $.tapToThePhone(ReportFileButtons.handingKey(table.itemName, ReportFileKind.pdf, FileHandling.share));
      await $.shareSheetOffers('.pdf');
    });

    phoneCase('redix-api #131, #208 R3: without downloadReports an item report\'s PDF and Excel show gray', ($) async {
      final manager = await Given.manager();
      await Given.entriesApproved(manager, [await Given.entry(manager)]);
      final table = await Given.firstPurchaseTable(manager);
      final member = await Given.member(manager, permissions: [Permission.seeExpenses, Permission.seeItemReports]);
      await onReports($, member);
      await openCategory($, member, table.category);
      await $.tapOn(ItemReportsScreen.itemKey(table.itemId));
      await $.goTo($(ReportFileButtons.buttonKey(table.itemName, ReportFileKind.pdf)));
      expect($.isEnabled(ReportFileButtons.buttonKey(table.itemName, ReportFileKind.pdf)), isFalse);
      expect($.isEnabled(ReportFileButtons.buttonKey(table.itemName, ReportFileKind.excel)), isFalse);
    });

    phoneCase('AC-30.1: a waiting entry is not in the report', ($) async {
      final manager = await Given.manager();
      await Given.entry(manager);
      final table = await Given.firstPurchaseTable(manager);
      await onReports($, manager);
      await $.pumpAndSettle();
      expect($(ItemReportsScreen.itemKey(table.itemId)), findsNothing);
    });

    phoneCase("BR-31, redix-api #184: with a table unticked someone sees only the others", ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager, permissions: [Permission.seePartnersEquity, Permission.seeItemReports]);
      final own = await Given.capitalTable(manager, 'B');
      final other = await Given.capitalTable(manager, 'C');
      await Given.tableUnticked(manager, member, other);
      await Given.entriesApproved(manager, [await Given.capitalMoney(manager, own), await Given.capitalMoney(manager, other)]);
      await $.fromTheHome(member, HomeScreen.builtInKey(member.projectId, await Given.itemNamed(manager, 'رأس المال')));
      await $.reach($(ItemReportScreen.rowsKey(own)));
      expect($(ItemReportScreen.rowsKey(other)), findsNothing);
    });

    phoneCase('redix-api #208 R1, R3: without seeItemReports an item\'s row is gray, saying it needs that permission', ($) async {
      final manager = await Given.manager();
      await Given.entriesApproved(manager, [await Given.entry(manager)]);
      final table = await Given.firstPurchaseTable(manager);
      final member = await Given.member(manager, permissions: [Permission.seeExpenses]);
      await onReports($, member);
      await openCategory($, member, table.category);
      await $.reach($(ItemReportsScreen.itemKey(table.itemId)));
      expect($.isEnabled(ItemReportsScreen.itemKey(table.itemId)), isFalse);
      await $.saysContaining(ItemReportsScreen.itemKey(table.itemId).subtitle, Permission.seeItemReports.lackedIn($.words));
    });
  });
}

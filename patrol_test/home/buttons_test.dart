// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/summary_side.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/home/summary_card.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/refused_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/payment_methods/payment_methods_screen.dart';
import 'package:redix/users/users_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new person in a new project holding [permissions], standing on its home.
Future<Person> onTheHomeHolding(PatrolIntegrationTester $, List<Permission> permissions) async {
  final member = await Given.member(await Given.manager(), permissions: permissions);
  await $.onTheHome(member);
  return member;
}

/// Checks the home's Project settings draw [button] for [member] gray: every control shows, gray without its permission (redix-api #208 R1).
Future<void> grayButton(PatrolIntegrationTester $, Person member, Key button) async {
  expect(await $.anyProjectSettingPage(button), isTrue);
  expect($.isEnabled(button), isFalse);
}

void main() {
  phoneClass('The buttons follow my permissions (UC-009, AC-36.2)', () {
    phoneCase('with seeUsers, Users opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.seeUsers]);
      await $.tapOn(HomeScreen.usersKey(member.projectId));
      await $.reach($(UsersScreen.newUserKey));
    });

    phoneCase('with seePaymentMethods, Payment methods opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.seePaymentMethods]);
      await $.tapOn(HomeScreen.paymentMethodsKey(member.projectId));
      await $.reach($(PaymentMethodsScreen.addKey));
    });

    phoneCase('with seeApprovals, Waiting for approval opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.seeApprovals]);
      await $.tapOn(HomeScreen.approvalsKey(member.projectId));
      await $.reach($(SearchIcons.searchKey));
    });

    phoneCase('with recordEntries, Add entry opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.recordEntries]);
      await $.tapOn(HomeScreen.addEntryKey(member.projectId));
      await $.reach($(AddEntryKeys.tableKey));
    });

    phoneCase('redix-api #131, #208 R3: with seeReports, seeExpenses and seeRevenue, Reports, المصروفات and الإيرادات open', ($) async {
      final member = await onTheHomeHolding($, [Permission.seeReports, Permission.seeExpenses, Permission.seeRevenue]);
      await $.tapOn(HomeScreen.reportsKey(member.projectId));
      await $.reach($(ReportsScreen.periodicHeadingKey));
      await $.back();
      await $.tapOn(HomeScreen.itemReportsKey(member.projectId, SummarySide.expenses));
      await $.reach($(SearchIcons.searchKey));
      await $.back();
      await $.tapOn(HomeScreen.itemReportsKey(member.projectId, SummarySide.revenue));
      await $.reach($(SearchIcons.searchKey));
    });

    phoneCase('redix-api #131: without seeReports, Reports, المصروفات and الإيرادات are gray, never hidden', ($) async {
      final member = await onTheHomeHolding($, []);
      final id = member.projectId;
      for (final key in [HomeScreen.reportsKey(id), HomeScreen.itemReportsKey(id, SummarySide.expenses), HomeScreen.itemReportsKey(id, SummarySide.revenue)]) {
        await $.goTo($(key));
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
      expect($.isEnabled(HomeScreen.contractsKey(id)), isTrue);
    });

    phoneCase("redix-api #226 D9: without seePartnersEquity رأس المال and توزيعات الأرباح are gray, never hidden; with it each opens its report", ($) async {
      final manager = await Given.manager();
      final capital = await Given.itemNamed(manager, 'رأس المال');
      final distributions = await Given.itemNamed(manager, 'توزيعات الأرباح');
      final without = await Given.member(manager, permissions: [Permission.seeItemReports]);
      await $.onTheHome(without);
      for (final item in [capital, distributions]) {
        await $.goTo($(HomeScreen.builtInKey(without.projectId, item)));
        expect($.isEnabled(HomeScreen.builtInKey(without.projectId, item)), isFalse, reason: item);
      }
      final holding = await Given.member(manager, permissions: [Permission.seePartnersEquity, Permission.seeItemReports]);
      await $.onTheHome(holding);
      await $.tapOn(HomeScreen.builtInKey(holding.projectId, distributions));
      await $.reach($(ItemReportScreen.totalKey));
    });

    phoneCase('everyone has Accounts, Suppliers, Contracts, Reports, المصروفات, الإيرادات, Actual balances, VAT, Documents, More info and My permissions', ($) async {
      final member = await onTheHomeHolding($, []);
      final id = member.projectId;
      for (final key in [HomeScreen.accountsKey(id), HomeScreen.suppliersKey(id), HomeScreen.contractsKey(id), HomeScreen.reportsKey(id), HomeScreen.itemReportsKey(id, SummarySide.expenses), HomeScreen.itemReportsKey(id, SummarySide.revenue), HomeScreen.vatKey(id), HomeScreen.documentsKey(id), HomeScreen.projectInfoKey(id), HomeScreen.myPermissionsKey(id)]) {
        await $.goTo($(key));
      }
    });

    phoneCase('AC-36.2: the buttons change when I switch to a project where I hold other permissions', ($) async {
      final mine = await Given.manager();
      final other = await Given.manager();
      await Given.joined(mine, by: other);
      await $.onTheHome(mine);
      await $.goTo($(HomeScreen.usersKey(mine.projectId)));
      await $.back();
      await $.openProject(other.projectId);
      await grayButton($, other, HomeScreen.usersKey(other.projectId));
    });

    phoneCase('without seeUsers, Users is gray', ($) async {
      final member = await onTheHomeHolding($, []);
      await grayButton($, member, HomeScreen.usersKey(member.projectId));
    });

    phoneCase('without seePaymentMethods, Payment methods is gray', ($) async {
      final member = await onTheHomeHolding($, []);
      await grayButton($, member, HomeScreen.paymentMethodsKey(member.projectId));
    });

    phoneCase('redix-api #208 R1: without their permissions, Project history, Permission requests and Join requests are gray', ($) async {
      final member = await onTheHomeHolding($, []);
      for (final button in [HomeScreen.projectHistoryKey(member.projectId), HomeScreen.permissionRequestsKey(member.projectId), HomeScreen.joinRequestsKey(member.projectId)]) {
        await grayButton($, member, button);
      }
    });

    phoneCase('redix-api #208 R1, R4: holding none of the seven, Accounts, Suppliers, Contracts and Documents are gray and the summary says what it needs', ($) async {
      final member = await Given.member(await Given.manager(), bare: true);
      await $.onTheHome(member);
      await $.says(SummaryCard.reasonKey, Permission.seeSummary.lackedIn($.words));
      for (final button in [HomeScreen.accountsKey(member.projectId), HomeScreen.suppliersKey(member.projectId), HomeScreen.contractsKey(member.projectId), HomeScreen.documentsKey(member.projectId)]) {
        await $.goTo($(button));
        expect($.isEnabled(button), isFalse, reason: '$button');
      }
    });

    phoneCase('without seeApprovals, Waiting for approval is gray', ($) async {
      final member = await onTheHomeHolding($, []);
      await grayButton($, member, HomeScreen.approvalsKey(member.projectId));
    });

    phoneCase('redix-api #208 D15: Approvals opened by its address, as a link or a notice opens it, without seeApprovals shows only why', ($) async {
      final member = await Given.member(await Given.manager());
      await $.openPathFromTheHome(member, ApprovalsScreen.pathOf(member.projectId));
      await $.says(RefusedScreen.reasonKey, Permission.seeApprovals.lackedIn($.words));
      expect($(ApprovalsScreen.historyKey), findsNothing);
    });

    phoneCase('redix-api #208 D15: a screen opened by its address with its permission opens as it is', ($) async {
      final member = await Given.member(await Given.manager());
      await $.openPathFromTheHome(member, AccountsScreen.pathOf(member.projectId));
      await $.reach($(AccountsScreen.historyKey));
      expect($(RefusedScreen.reasonKey), findsNothing);
    });

    phoneCase('without recordEntries Add entry is gray', ($) async {
      final member = await onTheHomeHolding($, []);
      await $.reach($(HomeScreen.addEntryKey(member.projectId)));
      expect($.isEnabled(HomeScreen.addEntryKey(member.projectId)), isFalse);
    });

    phoneCase('UC-073 D10, AC-57.2, redix-api #208 R1: without the project file\'s permissions More info holds تصدير الجداول, استيراد ملف, أرشفة المشروع and استرجاع المشروع gray', ($) async {
      final member = await Given.member(await Given.manager());
      await $.onMoreInfo(member);
      for (final button in [ProjectInfoScreen.exportTablesKey, ProjectInfoScreen.importFileKey, ProjectInfoScreen.archiveKey, ProjectInfoScreen.retrieveKey]) {
        await $.goTo($(button));
        expect($.isEnabled(button), isFalse, reason: '$button');
      }
    });

    phoneCase('redix-app #126 R1, R2, D3: a manager\'s Project settings hold no Main categories, Items or Columns: the web alone sets up a project', ($) async {
      await $.onTheHome(await Given.manager());
      for (var page = 0; page < $.projectSettingPageCount; page++) {
        for (final setup in [$.words.categoriesTitle, $.words.categoriesItems, $.words.columnsTitle]) {
          expect(find.descendant(of: $.projectSettingPages, matching: find.text(setup)), findsNothing, reason: setup);
        }
        await $.swipeProjectSettings();
      }
    });
  });
}

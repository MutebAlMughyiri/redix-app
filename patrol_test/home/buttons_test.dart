// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/settings/payment_methods_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/structure/items_screen.dart';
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

/// Checks the button [button] of the home is on no page of the Project settings, standing first on «صلاحياتي», which everyone has.
Future<void> noButton(PatrolIntegrationTester $, Person member, Key button) async {
  await $.goTo($(HomeScreen.myPermissionsKey(member.projectId)));
  expect(await $.anyProjectSettingPage(button), isFalse);
}

void main() {
  phoneClass('The buttons follow my permissions (UC-009, AC-36.2)', () {
    phoneCase('with manageUsers, Users opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.manageUsers]);
      await $.tapOn(HomeScreen.usersKey(member.projectId));
      await $.reach($(UsersScreen.newUserKey));
    });

    phoneCase('redix-api #196 R1: with manageStructure, Main categories, Items and Columns open', ($) async {
      final member = await onTheHomeHolding($, [Permission.manageStructure]);
      await $.tapOn(HomeScreen.categoriesKey(member.projectId));
      await $.reach($(CategoriesScreen.sideTitleKey(isRevenue: false)));
      await $.back();
      await $.tapOn(HomeScreen.itemsKey(member.projectId));
      await $.reach($(ItemsScreen.sideTitleKey(isRevenue: false)));
      await $.back();
      await $.tapOn(HomeScreen.columnsKey(member.projectId));
      await $.reach($(keyedBy(ColumnsScreen.nameKey)));
    });

    phoneCase('with manageSettings, Payment methods opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.manageSettings]);
      await $.tapOn(HomeScreen.paymentMethodsKey(member.projectId));
      await $.reach($(PaymentMethodsScreen.addKey));
    });

    phoneCase('with approveEntries, Waiting for approval opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.approveEntries]);
      await $.tapOn(HomeScreen.approvalsKey(member.projectId));
      await $.reach($(SearchIcons.searchKey));
    });

    phoneCase('with recordEntries, Add entry opens', ($) async {
      final member = await onTheHomeHolding($, [Permission.recordEntries]);
      await $.tapOn(HomeScreen.addEntryKey(member.projectId));
      await $.reach($(AddEntryScreen.tableKey));
    });

    phoneCase('redix-api #131: with seeReports, Reports, المصروفات and الإيرادات open', ($) async {
      final member = await onTheHomeHolding($, [Permission.seeReports]);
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
      await noButton($, other, HomeScreen.usersKey(other.projectId));
    });

    phoneCase('without manageUsers there is no Users', ($) async {
      final member = await onTheHomeHolding($, []);
      await noButton($, member, HomeScreen.usersKey(member.projectId));
    });

    phoneCase('redix-api #196 R1: without manageStructure there is no Main categories, Items or Columns', ($) async {
      final member = await onTheHomeHolding($, []);
      await noButton($, member, HomeScreen.categoriesKey(member.projectId));
      await noButton($, member, HomeScreen.itemsKey(member.projectId));
      await noButton($, member, HomeScreen.columnsKey(member.projectId));
    });

    phoneCase('without manageSettings there is no Payment methods', ($) async {
      final member = await onTheHomeHolding($, []);
      await noButton($, member, HomeScreen.paymentMethodsKey(member.projectId));
    });

    phoneCase('without approveEntries there is no Waiting for approval', ($) async {
      final member = await onTheHomeHolding($, []);
      await noButton($, member, HomeScreen.approvalsKey(member.projectId));
    });

    phoneCase('without recordEntries Add entry is gray', ($) async {
      final member = await onTheHomeHolding($, []);
      await $.reach($(HomeScreen.addEntryKey(member.projectId)));
      expect($.isEnabled(HomeScreen.addEntryKey(member.projectId)), isFalse);
    });

    phoneCase('UC-073 D10, AC-57.2: without «ملفات المشروع» there is no تصدير الجداول, استيراد ملف, أرشفة المشروع or استرجاع المشروع', ($) async {
      final member = await onTheHomeHolding($, []);
      await noButton($, member, HomeScreen.exportTablesKey(member.projectId));
      await noButton($, member, HomeScreen.importFileKey(member.projectId));
      await noButton($, member, HomeScreen.archiveKey(member.projectId));
      await noButton($, member, HomeScreen.retrieveKey(member.projectId));
    });
  });
}

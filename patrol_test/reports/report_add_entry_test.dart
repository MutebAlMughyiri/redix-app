// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/item_reports_screen.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('«إضافة قيد» on the report screens (UC-050, redix-api #228)', () {
    phoneCase("R7, R10: رأس المال's «إضافة قيد» opens Add entry on the first partner's table, its list رأس المال's tables alone", ($) async {
      final manager = await Given.manager();
      await Given.capitalTable(manager, 'Partner A');
      final partnerB = await Given.capitalTable(manager, 'Partner B');
      final purchase = await Given.firstPurchaseTable(manager);
      await $.fromTheHome(manager, HomeScreen.builtInKey(manager.projectId, await Given.itemNamed(manager, 'رأس المال')));
      await $.tapOn(ItemReportScreen.addEntryKey);
      await $.says(AddEntryScreen.tableKey.field.label, 'Partner A (${$.words.itemsCapital})');
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.optionKey(partnerB)));
      expect($(TablePicker.optionKey(purchase.tableId)), findsNothing);
    });

    phoneCase("R13, R10: المصروفات' «إضافة قيد» opens Add entry on the first expense table, its list the expense tables alone", ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      final capital = await Given.capitalTable(manager, 'Partner A');
      await $.fromTheHome(manager, HomeScreen.itemReportsKey(manager.projectId, SummarySide.expenses));
      await $.tapOn(ItemReportsScreen.addEntryKey);
      await $.saysContaining(AddEntryScreen.tableKey.field.label, table.itemName);
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(capital)), findsNothing);
    });

    phoneCase("R11: without recordPartnersEquity رأس المال's «إضافة قيد» is gray, naming the permission", ($) async {
      final manager = await Given.manager();
      await Given.capitalTable(manager, 'Partner A');
      final member = await Given.member(manager, permissions: [Permission.seePartnersEquity, Permission.seeItemReports]);
      await $.fromTheHome(member, HomeScreen.builtInKey(member.projectId, await Given.itemNamed(manager, 'رأس المال')));
      await $.reach($(ItemReportScreen.addEntryKey));
      expect($.isEnabled(ItemReportScreen.addEntryKey), isFalse);
      final tooltip = $.tester.widget<Tooltip>(find.ancestor(of: find.byKey(ItemReportScreen.addEntryKey), matching: find.byType(Tooltip)).first);
      expect(tooltip.message, Permission.recordPartnersEquity.lackedIn($.words));
    });
  });
}

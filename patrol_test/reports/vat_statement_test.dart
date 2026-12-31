// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/reports/quarter_picker.dart';
import 'package:redix/reports/report_file_kind.dart';
import 'package:redix/reports/file_handling.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/reports/vat_statement_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/steps.dart';

/// Signs [person] in and opens the VAT refund page.
Future<void> onStatement(PatrolIntegrationTester $, Person person) async {
  await $.openPathFromTheHome(person, VatStatementScreen.pathOf(person.projectId));
  await $.reach($(VatStatementScreen.fromKey));
}

/// The button of [kind] of the quarter the page opens on.
PatrolFinder fileButton(PatrolIntegrationTester $, ReportFileKind kind) => $(ReportFileButtons.buttonKey(VatStatementScreen.fileNameOf(quarterOf(DateTime.now())), kind));

/// Picks [day] in the date picker [field] opens, typing it into the picker's own text entry.
Future<void> pickDay(PatrolIntegrationTester $, Key field, DateTime day) async {
  await $.tapOn(field);
  await $.pumpAndSettle();
  await $.tester.tap(find.byIcon(Icons.edit_outlined));
  await $.pumpAndSettle();
  final typed = find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextField));
  await $(typed).enterText('${day.month.toString().padLeft(2, '0')}/${day.day.toString().padLeft(2, '0')}/${day.year}');
  await $.pumpAndSettle();
  await $.tester.tap(find.text(MaterialLocalizations.of($.tester.element(find.byType(DatePickerDialog))).okButtonLabel));
  await $.pumpAndSettle();
}

/// An approved purchase of [amount] that [manager] recorded today.
Future<void> approvedToday(Person manager, {num amount = 115}) async => Given.entriesApproved(manager, [await Given.entry(manager, amount: amount)]);

void main() {
  phoneClass('The VAT refund page (UC-056)', () {
    phoneCase('redix-app #113: the page opens on this quarter and lists its approved expenses, with how many they are and how many have no file', ($) async {
      final manager = await Given.manager();
      await approvedToday(manager);
      await onStatement($, manager);
      await $.reach($(VatStatementScreen.countKey));
      await $.saysContaining(VatStatementScreen.countKey, '1');
      await $.saysContaining(VatStatementScreen.withoutFilesKey, '1');
    });

    phoneCase('redix-app #113: an empty period lists nothing and grays both downloads', ($) async {
      final manager = await Given.manager();
      await onStatement($, manager);
      await $.reach($(VatStatementScreen.emptyKey));
      for (final kind in [ReportFileKind.excel, ReportFileKind.vatFiles]) {
        expect($.tester.widget<ButtonStyleButton>(fileButton($, kind)).enabled, isFalse);
      }
    });

    phoneCase('AC-32.2: a quarter button fills the period with its first and its last day', ($) async {
      final manager = await Given.manager();
      await onStatement($, manager);
      final year = DateTime.now().year;
      await $.tapOn(QuarterPicker.quarterKey(1));
      await $.pumpAndSettle();
      await $.says(VatStatementScreen.fromKey.label, formatDate(DateTime(year)));
      await $.says(VatStatementScreen.toKey.label, formatDate(DateTime(year, 3, 31)));
    });

    phoneCase('AC-32.2: the page hands on its workbook for the period shown', ($) async {
      final manager = await Given.manager();
      await approvedToday(manager);
      await onStatement($, manager);
      await $.reach(fileButton($, ReportFileKind.excel));
      await fileButton($, ReportFileKind.excel).tap();
      await $.pumpAndSettle();
      await $(ReportFileButtons.handingKey(VatStatementScreen.fileNameOf(quarterOf(DateTime.now())), ReportFileKind.excel, FileHandling.share)).tap(settlePolicy: SettlePolicy.noSettle);
      await $.shareSheetOffers('vat');
    });

    phoneCase('redix-app #113: the page hands on the files of the period shown as one ZIP', ($) async {
      final manager = await Given.manager();
      await approvedToday(manager);
      await onStatement($, manager);
      await $.reach(fileButton($, ReportFileKind.vatFiles));
      await fileButton($, ReportFileKind.vatFiles).tap();
      await $.pumpAndSettle();
      await $(ReportFileButtons.handingKey(VatStatementScreen.fileNameOf(quarterOf(DateTime.now())), ReportFileKind.vatFiles, FileHandling.share)).tap(settlePolicy: SettlePolicy.noSettle);
      await $.shareSheetOffers('vat');
    });

    phoneCase('AC-32.2: a period never ends before it starts: a first day after the last moves the last day to it', ($) async {
      final manager = await Given.manager();
      await onStatement($, manager);
      final day = DateTime.now().add(const Duration(days: 120));
      await pickDay($, VatStatementScreen.fromKey, day);
      await $.says(VatStatementScreen.fromKey.label, formatDate(day));
      await $.says(VatStatementScreen.toKey.label, formatDate(day));
    });

    phoneCase('the owner, 31 Dec 2026, redix-api #225 row 689: a period of two years less a day is kept as picked, the last day picker ending there', ($) async {
      final manager = await Given.manager();
      await onStatement($, manager);
      final first = DateTime(DateTime.now().year);
      final last = VatStatementScreen.lastDayFrom(first);
      await pickDay($, VatStatementScreen.toKey, last);
      await pickDay($, VatStatementScreen.fromKey, first);
      await $.says(VatStatementScreen.fromKey.label, formatDate(first));
      await $.says(VatStatementScreen.toKey.label, formatDate(last));
    });

    phoneCase('redix-api #131, #208 R3: without downloadVatStatement the list shows and both downloads show gray, never hidden', ($) async {
      final manager = await Given.manager();
      await approvedToday(manager);
      final member = await Given.member(manager, permissions: [Permission.seeVat]);
      await onStatement($, member);
      await $.reach($(VatStatementScreen.countKey));
      for (final kind in [ReportFileKind.excel, ReportFileKind.vatFiles]) {
        expect($.tester.widget<ButtonStyleButton>(fileButton($, kind)).enabled, isFalse);
      }
    });

    phoneCase('findings row 498, redix-api #106 R12, BR-26: the page is whoever sees every table\'s, and says why once a table is unticked for them', ($) async {
      final manager = await Given.manager();
      await approvedToday(manager);
      final member = await Given.member(manager, permissions: [Permission.seeVat, Permission.downloadVatStatement]);
      await onStatement($, member);
      await $.reach(fileButton($, ReportFileKind.excel));
      expect($.tester.widget<ButtonStyleButton>(fileButton($, ReportFileKind.excel)).enabled, isTrue);
      final table = await Given.firstPurchaseTable(manager);
      await Given.tableUnticked(manager, member, await Given.table(manager, table.itemId, 'الأعمدة'));
      await $.openPathFromTheHome(member, VatStatementScreen.pathOf(member.projectId));
      await $.reach($(VatStatementScreen.refusalKey));
    });
  });
}

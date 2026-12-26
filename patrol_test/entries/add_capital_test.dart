// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/account_field.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('Add money into رأس المال (UC-040)', () {
    phoneCase('redix-api #110, #193 R33: a partner\'s contribution is sent for approval from Add entry, into their table', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager, name: 'حساب المؤسسة');
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $(TablePicker.searchKey).enterText('C');
      await $.tapOn(TablePicker.optionKey(table));
      await $.pumpAndSettle();
      await $.fillAmount('5000');
      await $.tapOn(AccountField.accountKey(account));
      await $.goTo($(AddEntryScreen.sendKey));
      await $.picture('add-entry-capital');
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('redix-api #110, #193 R36, findings row 517 R3: with «سحب مبلغ» chosen in «نوع الحركة», it takes out', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fillAmount('700', movement: MovementType.minus);
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      final entry = (await Given.entries(manager)).single;
      expect((entry['kind'], entry['amount']), ('partnersEquity', -700));
    });

    phoneCase("R5, redix-api #226 G2: رأس المال is found by its word in the phone's language, in either spelling", ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $(TablePicker.searchKey).enterText($.words.itemsCapital.replaceAll('أ', 'ا'));
      await $.reach($(TablePicker.optionKey(table)));
    });

    phoneCase('a receipt is optional, and the amount is one figure', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fillAmount('700');
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase("R9, redix-api #208 R3, #226 D9: without recording the partners' equity no table of رأس المال is offered, recording revenue or not", ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final member = await Given.member(manager, permissions: [Permission.recordEntries, Permission.recordRevenue]);
      await $.onAddEntry(member);
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(table)), findsNothing);
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/ui/part_keys.dart';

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
      await $.fill(AddEntryScreen.amountKey, '5000');
      await $.tapOn(AccountField.accountKey(account));
      await $.goTo($(AddEntryScreen.sendKey));
      await $.picture('add-entry-capital');
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('redix-api #110, #129: with «سحب مبلغ» chosen in «نوع الحركة», it takes out (redix-api #193, R36)', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fill(AddEntryScreen.amountKey, '700');
      final movement = await Given.movement(manager, withdrawal: true);
      await $.tapOn(AddEntryScreen.columnKey(movement.key));
      await $.tapOn(AddEntryScreen.columnOptionKey(movement.key, movement.id).label);
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      final entry = (await Given.entries(manager)).single;
      expect((entry['kind'], entry['amount']), ('revenue', -700));
    });

    phoneCase('R5: رأس المال is found by its name, in either spelling', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $(TablePicker.searchKey).enterText('راس المال');
      await $.reach($(TablePicker.optionKey(table)));
    });

    phoneCase('a receipt is optional, and the amount is one figure', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table, search: 'C');
      await $.fill(AddEntryScreen.amountKey, '700');
      await $.tapOn(AccountField.accountKey(account));
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('R9: without moveMoney no table of رأس المال is offered', ($) async {
      final manager = await Given.manager();
      final table = await Given.capitalTable(manager, 'C');
      final member = await Given.member(manager, permissions: [Permission.recordEntries]);
      await $.onAddEntry(member);
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(table)), findsNothing);
    });
  });
}

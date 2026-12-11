// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new manager, their account, and the toggle «مرتجع» carrying the amount × −1, ticked in the first purchase table (redix-api #211 R1, R2); its key is answered.
Future<({Person manager, String account, String key})> withReturns() async {
  final manager = await Given.manager(project: 'مشروع B');
  final account = await Given.account(manager, name: 'حساب المؤسسة');
  final returns = await Given.column(manager, 'مرتجع', holds: 'toggle', action: 'negate');
  final table = await Given.firstPurchaseTable(manager);
  await Given.columnTicked(manager, table.itemId, table.tableId, returns['id'] as String);
  return (manager: manager, account: account, key: returns['key'] as String);
}

/// Whether the toggle [key] is ticked on Add entry.
bool ticked(PatrolIntegrationTester $, String key) => $.tester.widget<CheckboxListTile>(find.byKey(AddEntryScreen.columnKey(key))).value ?? false;

void main() {
  phoneClass('A toggle with an action (redix-api #211)', () {
    phoneCase('R1, R2, R16: «مرتجع» starts off, and ticked it counts the amount below zero', ($) async {
      final made = await withReturns();
      final table = await Given.firstPurchaseTable(made.manager);
      await $.onAddEntry(made.manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(made.manager);
      await $.goTo($(AddEntryScreen.columnKey(made.key)));
      expect(ticked($, made.key), isFalse);
      await $.fillAmount('50');
      await $.tapOn(AddEntryScreen.columnKey(made.key));
      expect(ticked($, made.key), isTrue);
      await $.choosePayment(made.manager, made.account);
      await $.picture('add-entry-toggle');
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], -50);
    });

    phoneCase('R5, D1: «سحب مبلغ» with «مرتجع» ticked counts above zero', ($) async {
      final made = await withReturns();
      final table = await Given.firstPurchaseTable(made.manager);
      await $.onAddEntry(made.manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(made.manager);
      await $.fillAmount('50', movement: MovementType.minus);
      await $.tapOn(AddEntryScreen.columnKey(made.key));
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], 50);
    });

    phoneCase('R6: an entry reopened shows its movement type and its toggle as it kept them, and saved again keeps its amount', ($) async {
      final made = await withReturns();
      final entry = await Given.entry(made.manager, sent: false, amount: 100, creditNote: true, columnValues: {made.key: 'true'});
      await $.onTheEntry(made.manager, entry);
      await $.tapOn(AddEntryScreen.changeKey);
      await $.reach($(AddEntryScreen.amountKey));
      expect($.typed(AddEntryScreen.amountKey), '100');
      expect($.tester.widget<SegmentedButton<MovementType>>(find.byKey(AddEntryScreen.movementKey)).selected, {MovementType.minus});
      await $.goTo($(AddEntryScreen.columnKey(made.key)));
      expect(ticked($, made.key), isTrue);
      await $.saveDraft();
      await $.messageShows('expenses.saved');
      expect((await Given.entries(made.manager)).single['amount'], 100);
    });
  });
}

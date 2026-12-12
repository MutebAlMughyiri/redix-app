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

/// A new manager, their account, and the toggle «مرتجع» ticked in the first purchase table in place of «نوع الحركة», a table taking one column that turns the
/// amount below zero (findings row 517); its key is answered.
Future<({Person manager, String account, String key})> withReturns() async {
  final manager = await Given.manager(project: 'مشروع B');
  final account = await Given.account(manager, name: 'حساب المؤسسة');
  final returns = await Given.column(manager, 'مرتجع', holds: 'toggle');
  final movement = await Given.columnNamed(manager, 'نوع الحركة');
  final table = await Given.firstPurchaseTable(manager);
  await Given.columnTicked(manager, table.itemId, table.tableId, returns['id'] as String, instead: movement['id'] as String);
  return (manager: manager, account: account, key: returns['key'] as String);
}

/// Whether the toggle [key] is ticked on Add entry.
bool ticked(PatrolIntegrationTester $, String key) => $.tester.widget<CheckboxListTile>(find.byKey(AddEntryScreen.columnKey(key))).value ?? false;

/// The movement type chosen on Add entry.
MovementType? movementChosen(PatrolIntegrationTester $) => $.tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryScreen.movementKey)).groupValue;

void main() {
  phoneClass('A return: one column turns the amount below zero (findings row 517)', () {
    phoneCase('R1, R2, R16: «مرتجع» starts off, and ticked it counts the amount below zero', ($) async {
      final made = await withReturns();
      final table = await Given.firstPurchaseTable(made.manager);
      await $.onAddEntry(made.manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(made.manager);
      await $.goTo($(AddEntryScreen.columnKey(made.key)));
      expect(ticked($, made.key), isFalse);
      expect(find.byKey(AddEntryScreen.movementKey), findsNothing);
      await $.fill(AddEntryScreen.amountKey, '50');
      await $.tapOn(AddEntryScreen.columnKey(made.key));
      expect(ticked($, made.key), isTrue);
      await $.choosePayment(made.manager, made.account);
      await $.picture('add-entry-toggle');
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], -50);
    });

    phoneCase('R2: «نوع الحركة» is radio buttons, «بدون» chosen where not required, and «سحب مبلغ» counts the amount below zero', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      final account = await Given.account(manager, name: 'حساب المؤسسة');
      final table = await Given.firstPurchaseTable(manager);
      final movement = await Given.columnNamed(manager, 'نوع الحركة');
      await Given.columnTicked(manager, table.itemId, table.tableId, movement['id'] as String, instead: movement['id'] as String);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(manager);
      await $.goTo($(AddEntryScreen.movementKey));
      expect(movementChosen($), MovementType.none);
      expect(find.byKey(AddEntryScreen.movementChoiceKey(MovementType.none)), findsOneWidget);
      await $.fillAmount('50', movement: MovementType.minus);
      expect(movementChosen($), MovementType.minus);
      await $.choosePayment(manager, account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(manager)).single['amount'], -50);
    });

    phoneCase('R2: a table requiring «نوع الحركة» offers no «بدون», and chooses nothing for the person', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      final table = await Given.firstPurchaseTable(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(manager);
      await $.goTo($(AddEntryScreen.movementKey));
      expect(find.byKey(AddEntryScreen.movementChoiceKey(MovementType.none)), findsNothing);
      expect(find.byKey(AddEntryScreen.movementChoiceKey(MovementType.plus)), findsOneWidget);
      expect(movementChosen($), MovementType.none);
    });

    phoneCase('R6: an entry reopened shows its toggle as it kept it, and saved again keeps its amount', ($) async {
      final made = await withReturns();
      final entry = await Given.entry(made.manager, sent: false, amount: 100, columnValues: {made.key: 'true'}, movement: MovementType.none);
      await $.onTheEntry(made.manager, entry);
      await $.tapOn(AddEntryScreen.changeKey);
      await $.reach($(AddEntryScreen.amountKey));
      expect($.typed(AddEntryScreen.amountKey), '100');
      await $.goTo($(AddEntryScreen.columnKey(made.key)));
      expect(ticked($, made.key), isTrue);
      await $.saveDraft();
      await $.messageShows('expenses.saved');
      expect((await Given.entries(made.manager)).single['amount'], -100);
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/entries/table_picker.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new manager, an account and a contract of [value], 0 for none set yet, standing on Add entry with the contract's table picked.
Future<({Person manager, String account, MadeContract contract})> onPayment(PatrolIntegrationTester $, {num value = 34000}) async {
  final manager = await Given.manager(project: 'مشروع B');
  final account = await Given.account(manager, name: 'حساب المؤسسة');
  final contract = await Given.contract(manager, value: value, name: 'مبلط الغربية');
  await $.onAddEntry(manager);
  await $.pickTable(contract.id, search: contract.name);
  return (manager: manager, account: account, contract: contract);
}

/// A payment of [amount] on [contract], approved.
Future<void> paid(Person manager, MadeContract contract, num amount) async {
  await Given.entriesApproved(manager, [await Given.contractorPayment(manager, contract, amount: amount)]);
}

void main() {
  phoneClass('Add a contractor payment (UC-027)', () {
    phoneCase('R10: a contract\'s table takes the payment, sent with its contract', ($) async {
      final made = await onPayment($);
      await $.fillAmount('35000');
      await $.reach($(AddEntryScreen.overrunKey));
      await $.picture('contractor-payment');
      await $.choosePayment(made.manager, made.account);
      await $.goTo($(AddEntryScreen.sendKey));
      await $.picture('contractor-payment-send');
      await $.sendEntry();
      await $.messageShows('contractorPayments.savedOverrun');
    });

    phoneCase('AC-12.1: value, paid and what remains show before saving', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await paid(manager, contract, 400);
      await $.onAddEntry(manager);
      await $.pickTable(contract.id, search: contract.name);
      await $.fillAmount('100');
      await $.pumpAndSettle();
      await $.says(AddEntryScreen.valueKey, '1,000.00');
      await $.says(AddEntryScreen.paidKey, '400.00');
      await $.says(AddEntryScreen.remainingKey, '500.00');
    });

    phoneCase('AC-07.1: an overrun alerts with its amount in brackets, and is still saved', ($) async {
      final made = await onPayment($, value: 1000);
      await $.fillAmount('1500');
      await $.pumpAndSettle();
      await $.reach($(AddEntryScreen.overrunKey));
      await $.says(AddEntryScreen.remainingKey, '(500.00)');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('contractorPayments.savedOverrun');
    });

    phoneCase('what waits shows beside what was paid, and counts', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await Given.contractorPayment(manager, contract, amount: 300);
      await $.onAddEntry(manager);
      await $.pickTable(contract.id, search: contract.name);
      await $.says(AddEntryScreen.pendingKey, '${$.words.contractsPending} 300.00');
      await $.says(AddEntryScreen.remainingKey, '700.00');
    });

    phoneCase('AC-07.2, redix-api #197 R2: a contract with no value yet shows no remaining, bar or alert', ($) async {
      await onPayment($, value: 0);
      await $.fillAmount('100');
      await $.pumpAndSettle();
      await $.says(AddEntryScreen.remainingKey, '—');
      expect($(AddEntryScreen.progressKey), findsNothing);
      expect($(AddEntryScreen.overrunKey), findsNothing);
    });

    phoneCase('AC-13.1: a payment outside the contract leaves what remains unchanged', ($) async {
      await onPayment($, value: 1000);
      await $.fillAmount('100');
      await $.tapOn(AddEntryScreen.outsideKey);
      await $.pumpAndSettle();
      await $.goTo($(AddEntryScreen.remainingKey));
      await $.says(AddEntryScreen.remainingKey, '1,000.00');
    });

    phoneCase('AC-14.1, redix-api findings row 517 R3, #211 R14: a deduction is money taken out, raises what remains, and is sent with no description', ($) async {
      final made = await onPayment($, value: 1000);
      await $.fillAmount('100', movement: MovementType.minus);
      await $.pumpAndSettle();
      await $.says(AddEntryScreen.remainingKey, '1,100.00');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('D16: a receipt taken is kept and sent', ($) async {
      final made = await onPayment($);
      await $.fillAmount('100');
      await $.tapOn(AddEntryScreen.cameraKey);
      await $.reach($(AddEntryScreen.invoicePictureKey));
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('D16: a payment is sent with no receipt', ($) async {
      final made = await onPayment($);
      await $.fillAmount('100');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('FR-41: its item\'s custom columns show and are sent', ($) async {
      final manager = await Given.manager();
      final column = await Given.column(manager, 'رقم المستخلص');
      final contract = await Given.contract(manager, columns: ['رقم المستخلص']);
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(contract.id, search: contract.name);
      await $.fill(AddEntryScreen.columnKey(column['key'] as String), '5');
      await $.fillAmount('100');
      await $.choosePayment(manager, account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('a disabled contract is not on offer', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await Given.contractDisabled(manager, contract.id);
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(contract.id)), findsNothing);
    });

    phoneCase('redix-api #211 R14: a deduction with no notes is sent, counted below zero', ($) async {
      final made = await onPayment($);
      await $.fillAmount('100', movement: MovementType.minus);
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], -100);
    });

    phoneCase('redix-api #197 R3, D1: a contract\'s table asks no supplier, even where it ticks المورد', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, columns: ['المورد']);
      await $.onAddEntry(manager);
      await $.pickTable(contract.id, search: contract.name);
      await $.reach($(AddEntryScreen.amountKey));
      expect($(AddEntryScreen.supplierKey), findsNothing);
    });
  });
}

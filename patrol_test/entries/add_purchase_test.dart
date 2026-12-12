// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new manager, an account and the first purchase table, standing on Add entry with the table picked.
Future<({Person manager, String account, ({String category, String itemId, String itemName, String tableId}) table})> onPurchase(PatrolIntegrationTester $) async {
  final manager = await Given.manager(project: 'مشروع B');
  final account = await Given.account(manager, name: 'حساب المؤسسة');
  final table = await Given.firstPurchaseTable(manager);
  await $.onAddEntry(manager);
  await $.pickTable(table.tableId);
  await $.chooseANewSupplier(manager);
  return (manager: manager, account: account, table: table);
}

void main() {
  phoneClass('Add a purchase (UC-022)', () {
    phoneCase('R5: one Add entry button on the home opens the screen', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $.reach($(HomeScreen.addEntryKey(manager.projectId)));
      await $(HomeScreen.addEntryKey(manager.projectId)).tap();
      await $.reach($(AddEntryScreen.tableKey));
    });

    phoneCase('R10: a purchase on an item\'s table is sent for approval', ($) async {
      final made = await onPurchase($);
      await $.tapOn(AddEntryScreen.cameraKey);
      await $.reach($(AddEntryScreen.invoicePictureKey));
      await $.fillAmount('1075');
      await $.picture('add-expense');
      await $.choosePayment(made.manager, made.account);
      await $.picture('add-expense-payment');
      await $.goTo($(AddEntryScreen.sendKey));
      await $.picture('add-expense-send');
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect(await Given.waitingIds(made.manager), hasLength(1));
    });

    phoneCase('FR-44: Field reaches the supplier sheet and its quick add from the entry', ($) async {
      final manager = await Given.manager();
      final field = await Given.member(manager, permissions: [Permission.recordEntries, Permission.addSupplier]);
      final table = await Given.firstPurchaseTable(manager);
      await $.onAddEntry(field);
      await $.pickTable(table.tableId);
      await $.tapOn(AddEntryScreen.supplierKey);
      await $.reach($(SupplierPicker.searchKey));
      await $(SupplierPicker.searchKey).enterText('مورد جديد');
      await $.reach($(SupplierPicker.quickAddKey));
    });

    phoneCase('R10: a named table takes the purchase, named as the table then its item', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      final named = await Given.table(manager, table.itemId, 'الجلاي');
      await $.onAddEntry(manager);
      await $.pickTable(named);
      await $.says(AddEntryScreen.tableKey.field.label, 'الجلاي (${table.itemName})');
    });

    phoneCase('the table sheet searches items and tables, Arabic spelling read as one', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'Category ${Given.unique()}');
      await Given.item(manager, category, 'أعمال الحفر');
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $(TablePicker.searchKey).enterText('اعمال');
      await $.idOf('tablePicker.option.', () => Given.entryTableNamed(manager, 'أعمال الحفر'));
    });

    phoneCase('D3: an entry with no file is sent, with no reason asked', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('100');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('Arabic digits count as the amount', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('٢٥٠');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], 250);
    });

    phoneCase('what was typed is what the entry holds, figure for figure', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('123.45');
      await $.fill(AddEntryScreen.descriptionKey, 'دفعة أولى');
      await $.choosePayment(made.manager, made.account);
      await $.saveDraft();
      await $.messageShows('expenses.saved');
      final entry = (await Given.entries(made.manager)).single;
      expect(entry['amount'], 123.45);
    });

    phoneCase('D10: the entry\'s one date is saved as its payment date', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('100');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['entryDate'], DateTime.now().toIso8601String().substring(0, 10));
    });

    phoneCase('FR-09: a photo is kept first, and shows on the entry', ($) async {
      final made = await onPurchase($);
      await $.tapOn(AddEntryScreen.cameraKey);
      await $.reach($(AddEntryScreen.invoicePictureKey));
      await $.fillAmount('1075');
      await $.choosePayment(made.manager, made.account);
      await $.saveDraft();
      await $.messageShows('expenses.saved');
      final entry = (await Given.entries(made.manager)).single['id'] as String;
      await $.tapOn(EntriesScreen.rowKey(entry));
      await $.reach($(AddEntryScreen.invoicePictureKey));
    });

    phoneCase('AC-41.1: custom columns are drawn, marked and sent', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      final column = await Given.column(manager, 'رقم الأمر');
      await Given.columnTicked(manager, table.itemId, table.tableId, column['id'] as String, required: true);
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(manager);
      await $.fill(AddEntryScreen.columnKey(column['key'] as String), '77');
      await $.fillAmount('100');
      await $.choosePayment(manager, account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
    });

    phoneCase('redix-api #196 G3: a column removed from the project is asked no more', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      final quantity = await Given.columnNamed(manager, 'العدد');
      await Given.columnRemoved(manager, quantity['id'] as String);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.goTo($(AddEntryScreen.amountKey));
      expect($(AddEntryScreen.columnKey(quantity['key'] as String)), findsNothing);
      expect($(AddEntryScreen.descriptionKey), findsOneWidget);
    });

    phoneCase('AC-43.1: the suppliers used most come first, under their title', ($) async {
      final manager = await Given.manager();
      final supplier = await Given.supplier(manager);
      await Given.entry(manager, supplierId: supplier);
      final table = await Given.firstPurchaseTable(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.tapOn(AddEntryScreen.supplierKey);
      await $.says(SupplierPicker.mostUsedKey, $.words.suppliersMostUsed);
      await $.reach($(SupplierPicker.rowKey(supplier)));
    });

    phoneCase('open question 4: with chargeAnyAccount any account is offered', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      final second = await Given.account(manager);
      final table = await Given.firstPurchaseTable(manager);
      final member = await Given.member(manager, permissions: [Permission.recordEntries, Permission.chargeAnyAccount]);
      await $.onAddEntry(member);
      await $.pickTable(table.tableId);
      await $.tapOn(PaymentMethodField.paymentMethodKey((await Given.paymentMethods(manager)).first['id'] as String));
      await $.goTo($(AccountField.accountKey(account)));
      await $.goTo($(AccountField.accountKey(second)));
    });

    phoneCase('AC-14.1, redix-api findings row 517 R3, #211 R14: a deduction is money taken out, sent with no description', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('50', movement: MovementType.minus);
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], -50);
    });

    phoneCase('R7: only tables of the expenses are offered to whoever moves no money', ($) async {
      final manager = await Given.manager();
      final capital = await Given.capitalTable(manager, 'A');
      final member = await Given.member(manager, permissions: [Permission.recordEntries]);
      await $.onAddEntry(member);
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(capital)), findsNothing);
    });

    phoneCase('a table search that finds nothing says so', ($) async {
      final manager = await Given.manager();
      await $.onAddEntry(manager);
      await $.tapOn(AddEntryScreen.tableKey);
      await $(TablePicker.searchKey).enterText('لا يوجد ${Given.unique()}');
      await $.reach($(TablePicker.noMatchKey));
    });

    phoneCase('an amount that is not a number is refused here', ($) async {
      await onPurchase($);
      await $.fillAmount('abc');
      await $.sendEntry();
      await $.says(AddEntryScreen.messageKey, $.words.expensesInvalidAmount);
    });

    phoneCase('a missing table or amount is refused here', ($) async {
      final manager = await Given.manager();
      await $.onAddEntry(manager);
      await $.sendEntry();
      await $.reach($(AddEntryScreen.messageKey));
      expect(await Given.entries(manager), isEmpty);
    });

    phoneCase('AC-41.1: a required custom column left empty is refused', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      final column = await Given.column(manager, 'رقم الأمر');
      await Given.columnTicked(manager, table.itemId, table.tableId, column['id'] as String, required: true);
      final account = await Given.account(manager);
      await $.onAddEntry(manager);
      await $.pickTable(table.tableId);
      await $.chooseANewSupplier(manager);
      await $.fillAmount('100');
      await $.choosePayment(manager, account);
      await $.sendEntry();
      await $.says(AddEntryScreen.messageKey, $.words.expensesRequiredColumnMissing);
    });

    phoneCase('redix-api #211 D2: the movement type starts empty, and a table requiring it does not send an entry without one', ($) async {
      final made = await onPurchase($);
      await $.goTo($(AddEntryScreen.movementKey));
      expect($.tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryScreen.movementKey)).groupValue, MovementType.none);
      await $.fill(AddEntryScreen.amountKey, '50');
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.says(AddEntryScreen.movementErrorKey, $.words.expensesRequiredColumnMissing);
      expect(await Given.entries(made.manager), isEmpty);
    });

    phoneCase('redix-api #211 R14: a deduction with no notes is sent, counted below zero', ($) async {
      final made = await onPurchase($);
      await $.fillAmount('50', movement: MovementType.minus);
      await $.choosePayment(made.manager, made.account);
      await $.sendEntry();
      await $.messageShows('expenses.sent');
      expect((await Given.entries(made.manager)).single['amount'], -50);
    });

    phoneCase('open question 4: without chargeAnyAccount only the accounts held are offered', ($) async {
      final manager = await Given.manager();
      final other = await Given.account(manager);
      final table = await Given.firstPurchaseTable(manager);
      final member = await Given.member(manager, permissions: [Permission.recordEntries]);
      final custody = await Given.account(manager, name: 'كاش مع العضو', custodian: member);
      await $.onAddEntry(member);
      await $.pickTable(table.tableId);
      await $.goTo($(AccountField.accountKey(custody)));
      expect($(AccountField.accountKey(other)), findsNothing);
    });

    phoneCase('AC-40.1: a disabled payment method is not offered', ($) async {
      final made = await onPurchase($);
      final methods = await Given.paymentMethods(made.manager);
      await Given.paymentMethodDisabled(made.manager, methods.first['id'] as String);
      await $.back();
      await $.pullDown();
      await $.tapOn(HomeScreen.addEntryKey(made.manager.projectId));
      await $.pickTable(made.table.tableId);
      await $.goTo($(PaymentMethodField.paymentMethodKey(methods.last['id'] as String)));
      expect($(PaymentMethodField.paymentMethodKey(methods.first['id'] as String)), findsNothing);
    });

    phoneCase('AC-05.3: a disabled item is not offered in Add entry', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      await Given.itemDisabled(manager, table.itemId);
      await $.fromTheHome(manager, HomeScreen.addEntryKey(manager.projectId));
      await $.tapOn(AddEntryScreen.tableKey);
      await $.reach($(TablePicker.searchKey));
      expect($(TablePicker.optionKey(table.tableId)), findsNothing);
    });

    phoneCase('redix-api #208 R1, R6: without attachInvoices a purchase\'s camera and file buttons stand gray', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager, permissions: [Permission.recordEntries, Permission.chargeAnyAccount]);
      await $.onAPurchase(member);
      for (final key in [AddEntryScreen.cameraKey, AddEntryScreen.filesKey]) {
        await $.goTo($(key));
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
    });
  });
}

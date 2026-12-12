// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/suppliers/supplier_picker.dart';

import 'given.dart';
import 'steps.dart';

/// The steps of filling in Add entry, shared by every class that enters money.
extension EntrySteps on PatrolIntegrationTester {
  /// Signs [person] in and opens Add entry from the home of their project.
  Future<void> onAddEntry(Person person) async {
    await fromTheHome(person, HomeScreen.addEntryKey(person.projectId));
    await reach(this(AddEntryScreen.tableKey));
  }

  /// Signs [person] in and opens Add entry on the first table a purchase goes to, whose columns ask a supplier.
  Future<void> onAPurchase(Person person) async {
    final table = await Given.firstPurchaseTable(person);
    await onAddEntry(person);
    await pickTable(table.tableId);
  }

  /// Signs [person] in and opens the entry [entry] from the home of their project.
  Future<void> onTheEntry(Person person, String entry) async {
    await onTheHome(person);
    await tapOn(EntriesScreen.rowKey(entry));
    await reach(this(AddEntryScreen.statusKey));
  }

  /// Picks the table [tableId] in Add entry, typing [search] into the sheet first when it may be further down the list.
  Future<void> pickTable(String tableId, {String search = ''}) async {
    await tapOn(AddEntryScreen.tableKey);
    await reach(this(TablePicker.searchKey));
    if (search.isNotEmpty) {
      await this(TablePicker.searchKey).enterText(search);
    }
    await this(TablePicker.optionKey(tableId)).waitUntilExists();
    await tapOn(TablePicker.optionKey(tableId));
    await pumpAndSettle();
  }

  /// Chooses [movement] as the movement type (redix-api findings row 517 R3), and types [amount].
  Future<void> fillAmount(String amount, {MovementType movement = MovementType.plus}) async {
    await tapOn(AddEntryScreen.movementChoiceKey(movement));
    await fill(AddEntryScreen.amountKey, amount);
  }

  /// Picks the supplier [supplierId] in Add entry.
  Future<void> chooseSupplier(String supplierId) async {
    await tapOn(AddEntryScreen.supplierKey);
    await tapOn(SupplierPicker.rowKey(supplierId));
    await pumpAndSettle();
  }

  /// Registers a new supplier as [person] and picks it in Add entry, as a purchase asks.
  Future<void> chooseANewSupplier(Person person) async => chooseSupplier(await Given.supplier(person));

  /// Chooses how an expense was paid: the first method the project offers, unless [methodId] is given, and the account [accountId] among those the method pays from
  /// (redix-app #109).
  Future<void> choosePayment(Person person, String accountId, {String methodId = ''}) async {
    final method = methodId.isEmpty ? (await Given.paymentMethods(person)).first['id'] as String : methodId;
    await tapOn(PaymentMethodField.paymentMethodKey(method));
    await tapOn(AccountField.accountKey(accountId));
    await pumpAndSettle();
  }

  /// Sends the entry for approval.
  Future<void> sendEntry() async {
    await tapOn(AddEntryScreen.sendKey);
  }

  /// Keeps the entry as a draft.
  Future<void> saveDraft() async {
    await tapOn(AddEntryScreen.draftKey);
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';
import '../accounts/account.dart';
import '../accounts/offered_accounts.dart';
import '../config/app_config.dart';
import '../config/limit.dart';
import '../expenses/payment_choice.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../settings/payment_methods.dart';
import '../structure/project_column.dart';
import '../structure/column_holds.dart';
import '../structure/project_columns.dart';
import '../suppliers/supplier.dart';
import '../words/word_getters.g.dart';
import 'entry_tables.dart';
import 'movement_type.dart';
import 'saved_entry.dart';
import '../attachments/entry_file.dart';

/// What إضافة قيد holds of an entry (UC-022, UC-027, redix-api #230 B1): the values typed and chosen, what stops it being sent as it stands, and the body sent for it.
/// The screen asks and shows; this decides from the values, asking the project's [ProjectColumns], the accounts on offer and the payment methods.
class AddEntryForm {
  /// The form of the entry [editingId], or of a new one for the day [today] answers, asking the columns its table ticks of [columns], paid from [expenseAccounts] or into
  /// [revenueAccounts] by one of [paymentMethods].
  AddEntryForm({required this._editingId, required this._today, required this._columns, required this._expenseAccounts, required this._revenueAccounts, required this._paymentMethods});

  final String _editingId;
  final DateTime Function() _today;
  final ProjectColumns _columns;
  final OfferedAccounts _expenseAccounts;
  final OfferedAccounts _revenueAccounts;
  final PaymentMethods _paymentMethods;

  /// The entry's id: the one being changed, or one made on the phone for a new entry the first time it is asked, so it is kept once however often it is sent.
  late final entryId = _editingId.isEmpty ? const Uuid().v7() : _editingId;

  /// The amount, as typed, above zero (redix-api UC-013).
  final amount = TextEditingController();

  /// «الوصف», the entry's one description (redix-api #129 D1).
  final description = TextEditingController();

  /// The values typed under the table's own columns, by their keys (redix-api #129).
  final columnValues = <String, String>{};

  /// The file picked for it, and its id once the API keeps it.
  final file = EntryFile();

  /// The table it goes into; none until one is chosen.
  var table = EntryTable.none();

  /// The supplier it is from; none for none.
  var supplier = Supplier.none();

  /// The day it is for: today in the project, by the server's clock, the first time it is asked.
  late var date = _today();

  /// Its movement type; none until one is chosen.
  var movement = MovementType.none;

  /// Whether a contract's payment is outside its contract.
  var isOutside = false;

  /// How it is paid: the payment method and the account.
  final payment = PaymentChoice();

  /// The entry being changed, as it was read, whose last change a change sends back (the owner, 28 Dec 2026); none for a new one.
  var saved = SavedEntry.none();

  /// Fills the form from [saved], the entry being changed (UC-033), its supplier [supplier]. Its amount shows as typed, above zero, under its movement type
  /// (redix-api UC-013).
  void fill(SavedEntry saved, Supplier supplier) {
    this.saved = saved;
    this.supplier = supplier;
    isOutside = saved.isOutsideContract;
    description.text = saved.description;
    payment
      ..accountId = saved.accountId
      ..paymentMethodId = saved.paymentMethodId;
    date = saved.date;
    movement = saved.movement;
    amount.text = formatPlain(saved.amount.abs());
    file.attachmentId = saved.attachmentId;
    columnValues.addAll(saved.columnValues);
  }

  /// The project's columns the table asks of an entry in it, in the project's one order (redix-api #196 D3).
  Iterable<ProjectColumn> get asked => _columns.all.where((column) => table.asks(column.key));

  /// Whether a column of the table holds [holds].
  bool asks(ColumnHolds holds) => asked.any((column) => column.holds == holds);

  /// The accounts the table's entry may use.
  OfferedAccounts get accounts => table.isExpense ? _expenseAccounts : _revenueAccounts;

  /// The accounts the entry may go through, as its form offers them (redix-app #109).
  List<Account> get _offered => payment.offeredIn(accounts.all, _paymentMethods.all);

  /// True while the payment method pays from no account the user may use: it cannot be sent (R8).
  bool get noAccountForMethod => accounts.all.any((account) => account.isActive) && _offered.isEmpty;

  String get _accountId => payment.chosenAccountIn(_offered);

  double get _typedAmount {
    final number = parseNumber(amount.text);
    return number.isNaN ? 0 : number;
  }

  /// The amount as the entry counts it: as typed, below zero when it sets its table's one minus column on - a toggle ticked, «نوع الحركة» at «سحب مبلغ» - as the
  /// API's entries.Request.Counted counts it (findings row 517).
  double get counted => asked.any(_setsOn) ? -_typedAmount : _typedAmount;

  bool _setsOn(ProjectColumn column) => switch (column.holds) {
    ColumnHolds.movement => movement == MovementType.minus,
    ColumnHolds.toggle => valueOf(column) == ProjectColumn.on,
    ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list || ColumnHolds.entryDate || ColumnHolds.entryAmount ||
        ColumnHolds.description || ColumnHolds.supplier || ColumnHolds.account || ColumnHolds.paymentMethod || ColumnHolds.agreement || ColumnHolds.file => false,
  };

  /// What is sent for the entry, whatever its table (redix-api #110): what every entry has, what its table's columns ask, and the values they keep (redix-api #193).
  Map<String, Object> body(bool submit) => {
    'id': entryId,
    if (!table.isNone) ...{'itemId': table.itemId, 'tableId': table.id},
    'date': apiDate(date),
    if (asks(ColumnHolds.movement) && movement != MovementType.none) 'movement': movement.name,
    if (amount.text.trim().isNotEmpty) 'amount': parseNumber(amount.text),
    if (asks(ColumnHolds.description)) 'description': description.text,
    if (asks(ColumnHolds.supplier) && supplier.id.isNotEmpty) 'supplierId': supplier.id,
    if (_accountId.isNotEmpty) 'accountId': _accountId,
    if (asks(ColumnHolds.paymentMethod) && payment.paymentMethodId.isNotEmpty) 'paymentMethodId': payment.paymentMethodId,
    if (asks(ColumnHolds.agreement)) 'isOutsideContract': isOutside,
    if (asks(ColumnHolds.file) && file.attachmentId.isNotEmpty) 'attachmentId': file.attachmentId,
    'columnValues': {for (final column in asked.where((column) => column.holds.isValue)) column.key: column.holds.toSend(valueOf(column))},
    'submit': submit,
    'lastChange': saved.lastChange,
  };

  /// The value typed for [column]; empty for none.
  String valueOf(ProjectColumn column) => columnValues[column.key] ?? '';

  /// Whether nothing was given for [column], by what it holds.
  bool _isEmpty(ProjectColumn column) => switch (column.holds) {
    ColumnHolds.description => description.text.trim().isEmpty,
    ColumnHolds.supplier => supplier.id.isEmpty,
    ColumnHolds.account => _accountId.isEmpty,
    ColumnHolds.paymentMethod => payment.paymentMethodId.isEmpty,
    ColumnHolds.file => file.picked.isNone && file.attachmentId.isEmpty,
    ColumnHolds.movement => movement == MovementType.none,
    ColumnHolds.entryDate || ColumnHolds.entryAmount || ColumnHolds.agreement => false,
    ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list || ColumnHolds.toggle => valueOf(column).trim().isEmpty,
  };

  /// What stops this being sent as it stands, as the API refuses it, and the key of the column it is about, in the API's order (redix-api #107 R2): no table; an amount that is
  /// no number or has more than two decimals; a description longer than an entry keeps (BR-11); an amount not above zero (redix-api UC-013); a value its column refuses (FR-41); or,
  /// when [submit], the first of the required columns left empty, the movement type among them (redix-api #211 D2). The refusal is empty when nothing does.
  ({String refusal, String columnKey}) whatIsWrong(bool submit) {
    String keyOf(Iterable<ProjectColumn> columns) => columns.map((column) => column.key).firstOrNull ?? '';
    if (table.isNone) {
      return (refusal: WordKey.expensesUnknownTable, columnKey: '');
    }
    if (amount.text.trim().isNotEmpty && !isMoney(amount.text)) {
      return (refusal: WordKey.expensesInvalidAmount, columnKey: '');
    }
    if (noAccountForMethod) {
      return (refusal: WordKey.expensesAccountNotOffered, columnKey: '');
    }
    if (config.isTooLong(description.text, Limit.entryDescription)) {
      return (refusal: WordKey.expensesInvalidDescription, columnKey: '');
    }
    if (_typedAmount <= 0) {
      return (refusal: WordKey.expensesInvalidAmount, columnKey: '');
    }
    final unfit = keyOf(asked.where((column) => column.holds.isValue && !_isEmpty(column) && !column.holds.accepts(valueOf(column).trim())));
    if (unfit.isNotEmpty) {
      return (refusal: WordKey.expensesInvalidColumnValue, columnKey: unfit);
    }
    final empty = keyOf(asked.where((column) => submit && table.requires(column) && _isEmpty(column)));
    return (refusal: empty.isEmpty ? '' : WordKey.expensesRequiredColumnMissing, columnKey: empty);
  }

  /// Lets go of the fields' text.
  void dispose() {
    for (final controller in [amount, description]) {
      controller.dispose();
    }
  }
}

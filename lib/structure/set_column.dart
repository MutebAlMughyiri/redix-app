// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../format/number_format.dart';
import 'project_list.dart';

/// What a column holds (redix-api #193, R3), as the API names it, each knowing its word.
enum ColumnHolds {
  /// Free text.
  text('columns.typeText'),

  /// A number, such as an area.
  number('columns.typeNumber'),

  /// An amount of money.
  money('columns.typeMoney'),

  /// A date.
  date('columns.typeDate'),

  /// A choice of one of the project's lists.
  list('columns.typeList'),

  /// The entry's date, which every set has (R7).
  entryDate('columns.typeEntryDate'),

  /// The entry's amount, which every set has (R7).
  entryAmount('columns.typeEntryAmount'),

  /// «الوصف», what the entry says.
  description('columns.typeDescription'),

  /// The entry's supplier.
  supplier('columns.typeSupplier'),

  /// The account the entry moves money in.
  account('columns.typeAccount'),

  /// How the entry was paid.
  paymentMethod('columns.typePaymentMethod'),

  /// Inside its contract or outside it.
  agreement('columns.typeAgreement'),

  /// The entry's file.
  file('columns.typeFile');

  const ColumnHolds(this.wordKey);

  /// The key of the word that names what it holds.
  final String wordKey;

  /// True for the date and the amount, which no set is without (R7).
  bool get isFixed => this == entryDate || this == entryAmount;

  /// True for what an entry keeps under the column's key, which a set may hold more than once; false for a fact with a place of its own in the entry.
  bool get isValue => index <= list.index;
}

/// A column (العمود) of one of the project's column sets, as the API answers it. The rules live in the API; the app only draws what it is told.
class SetColumn {
  /// The column the API describes in [json].
  SetColumn.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      key = json['key'] as String,
      name = json['name'] as String,
      holds = ColumnHolds.values.byName(json['holds'] as String),
      listId = json['listId'] as String? ?? '',
      choices = [for (final choice in json['choices'] as List<dynamic>) ListChoice.fromJson(choice as Map<String, dynamic>)],
      isRequired = json['isRequired'] as bool,
      showInReports = json['showInReports'] as bool;

  /// The column's id.
  final String id;

  /// What names this column in an entry's values.
  final String key;

  /// The column's name, as it was typed.
  final String name;

  /// What it holds.
  final ColumnHolds holds;

  /// The project's list it offers; empty for anything but a list.
  final String listId;

  /// The choices of its list, each with its id and sign, a stopped one included; empty for anything but a list.
  final List<ListChoice> choices;

  /// Whether entry asks for it.
  final bool isRequired;

  /// Whether it prints in the reports.
  final bool showInReports;

  /// What its field of Add entry is called: its name, marked when it must be given.
  String get label => isRequired ? '$name *' : name;

  /// The sign of what [values] chose in the one list of [columns], a table's, whose choices carry a sign (redix-api #129); none when there is none or nothing was chosen. It says
  /// whether a total kept negative was typed as a plain amount, as a credit note's is.
  static ChoiceSign signOf(List<SetColumn> columns, Map<String, String> values) => columns
      .expand((column) => column.choices.where((choice) => choice.id == values[column.key]))
      .map((choice) => choice.sign)
      .firstWhere((sign) => sign != ChoiceSign.none, orElse: () => ChoiceSign.none);

  /// The choices an entry is offered, its own [chosen] one among them though it is stopped (redix-api #193, D4).
  List<ListChoice> offeredTo(String chosen) => choices.where((choice) => choice.isOffered || choice.id == chosen).toList();

  /// Whether an entry may give it [typed], as the API's structure.Accepts takes a value (FR-41, redix-api #107 R2): a number or money not negative with at most two
  /// decimals; any other value typed no longer than the API's columnValueMaxLength; a date and a list's choice, which their pickers give.
  bool accepts(String typed) => switch (holds) {
    ColumnHolds.number || ColumnHolds.money => isMoney(typed) && parseNumber(typed) >= 0,
    ColumnHolds.text => !config.isTooLong(typed, Limit.columnValue),
    _ => true,
  };

  /// What the API is sent for [typed]: a number in Western digits with no separators, anything else as it is.
  String valueToSend(String typed) {
    final number = holds == ColumnHolds.number || holds == ColumnHolds.money ? parseNumber(typed) : double.nan;
    return number.isNaN ? typed : number.toString();
  }
}

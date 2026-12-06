// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../format/number_format.dart';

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

  /// One of the column's own choices (redix-api #196, D4).
  list('columns.typeList'),

  /// The entry's date, which every table has (R7).
  entryDate('columns.typeEntryDate'),

  /// «نوع الحركة», whether the entry adds its amount or takes it out, which every table has (R7).
  movement('columns.typeMovement'),

  /// The entry's amount, which every table has (R7).
  entryAmount('columns.typeEntryAmount'),

  /// «الوصف», what the entry says, which every table has (R7).
  description('columns.typeDescription'),

  /// The entry's supplier.
  supplier('columns.typeSupplier'),

  /// The account the entry moves money in, which every table has (R7).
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

  /// True for the five columns every table ticks: the date, the description, the movement type, the account and the amount (redix-api #196 R7).
  bool get isFixed => this == entryDate || this == description || this == movement || this == account || this == entryAmount;

  /// True for the four fixed columns every entry gives, whatever its table says; the description is required where its table says (R8).
  bool get isAlwaysRequired => isFixed && this != description;

  /// True for what an entry keeps under the column's key, which a project may hold more than once; false for a fact with a place of its own in the entry, one
  /// column of each per project (G4).
  bool get isValue => index <= list.index;
}

/// One choice of a list column: its id, which an entry keeps, its name, and whether an entry is still offered it (redix-api #196, D4).
class ColumnChoice {
  /// The choice the API describes in [json].
  ColumnChoice.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      isOffered = json['isOffered'] as bool;

  /// The choice's id: what an entry's value holds once it is chosen.
  final String id;

  /// The choice's name, as it was typed.
  final String name;

  /// False once stopped: entry no longer offers it, and what chose it keeps it.
  final bool isOffered;
}

/// A list column's choice as its dialog has it typed (redix-api #196 D4): the [id] of one held, empty for a new one, its [name], and whether entries are [isOffered] it.
typedef TypedChoice = ({String id, String name, bool isOffered});

/// A column (العمود) of the project, made once on Columns and ticked by its tables (redix-api #196, R2, R3), as the API answers it. Whether an entry must give it is
/// each table's own (R8). The rules live in the API; the app only draws what it is told.
class ProjectColumn {
  /// The column the API describes in [json].
  ProjectColumn.fromJson(Map<String, dynamic> json)
    : this._(
        json['id'] as String,
        json['key'] as String,
        json['name'] as String,
        ColumnHolds.values.byName(json['holds'] as String),
        json['showInReports'] as bool,
        [for (final choice in json['choices'] as List<dynamic>? ?? const []) ColumnChoice.fromJson(choice as Map<String, dynamic>)],
      );

  /// No column, which a new one starts from: text, printed in the reports, as the web's popup starts it.
  ProjectColumn.none() : this._('', '', '', ColumnHolds.text, true, const []);

  ProjectColumn._(this.id, this.key, this.name, this.holds, this.showInReports, this.choices);

  /// The column's id.
  final String id;

  /// What names this column in an entry's values.
  final String key;

  /// The column's name, the same in every table (D5).
  final String name;

  /// What it holds, which never changes (D6).
  final ColumnHolds holds;

  /// Whether it prints in the reports.
  final bool showInReports;

  /// A list column's choices, a stopped one included, in order; empty for any other.
  final List<ColumnChoice> choices;

  /// The same column holding [choices], for showing a new order at once.
  ProjectColumn withChoices(List<ColumnChoice> choices) => ProjectColumn._(id, key, name, holds, showInReports, choices);

  /// The choices an entry is offered, its own [chosen] one among them though it is stopped (redix-api #193, D4).
  List<ColumnChoice> offeredTo(String chosen) => choices.where((choice) => choice.isOffered || choice.id == chosen).toList();

  /// Whether an entry may give it [typed], as the API's structure.Accepts takes a value (FR-41, redix-api #107 R2): a number or money not negative with at most two
  /// decimals; any other value typed no longer than the API's columnValueMaxLength; a date and a choice, which their pickers give.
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

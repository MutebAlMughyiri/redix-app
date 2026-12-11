// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../format/number_format.dart';

/// What a column holds (redix-api #193, R3), as the API names it.
enum ColumnHolds {
  /// Free text.
  text,

  /// A number, such as an area.
  number,

  /// An amount of money.
  money,

  /// A date.
  date,

  /// One of the column's own choices (redix-api #196, D4).
  list,

  /// «نعم أو لا», on or off: kept as [ProjectColumn.on] when on, nothing when off (redix-api #211 D9).
  toggle,

  /// The entry's date, which every table has (R7).
  entryDate,

  /// «نوع الحركة», whether the entry adds its amount or takes it out, which a table asks or not (redix-api #211 D7).
  movement,

  /// The entry's amount, which every table has (R7).
  entryAmount,

  /// «الوصف», what the entry says, which every table has (R7).
  description,

  /// The entry's supplier.
  supplier,

  /// The account the entry moves money in, which every table has (R7).
  account,

  /// How the entry was paid.
  paymentMethod,

  /// Inside its contract or outside it.
  agreement,

  /// The entry's file.
  file;

  /// True for what an entry keeps under the column's key, which a project may hold more than once; false for a fact with a place of its own in the entry, one
  /// column of each per project (G4).
  bool get isValue => index <= toggle.index;
}

/// What a column does to its entry's amount when the entry sets it on (redix-api #211 R2, D6), as the API names it.
enum ColumnAction {
  /// Nothing: the column is a label.
  none,

  /// The amount × −1.
  negate,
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
        ColumnAction.values.byName(json['action'] as String),
        [for (final choice in json['choices'] as List<dynamic>? ?? const []) ColumnChoice.fromJson(choice as Map<String, dynamic>)],
      );


  ProjectColumn._(this.id, this.key, this.name, this.holds, this.action, this.choices);

  /// What a toggle keeps when it is on (redix-api #211 D9).
  static const on = 'true';

  /// The column's id.
  final String id;

  /// What names this column in an entry's values.
  final String key;

  /// The column's name, the same in every table (D5).
  final String name;

  /// What it holds, which never changes (D6).
  final ColumnHolds holds;

  /// What it does to the amount of an entry that sets it on (redix-api #211 R2, R12).
  final ColumnAction action;

  /// [amount] turned by the column's action, as the API's structure.Action.Applied turns it (redix-api #211 D11).
  double applied(double amount) => action == ColumnAction.negate ? -amount : amount;

  /// A list column's choices, a stopped one included, in order; empty for any other.
  final List<ColumnChoice> choices;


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

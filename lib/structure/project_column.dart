// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../config/app_config.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';

/// What a column holds (redix-api #193, R3), as the API names it, and what each accepts, sends and shows: a member that names none takes the
/// constructor's default (redix-api #156).
enum ColumnHolds {
  /// Free text.
  text(isValue: true, accepts: _fitsColumn),

  /// A number, such as an area.
  number(isValue: true, accepts: _isMoneyNotNegative, toSend: _plainNumber, shown: _asNumber),

  /// An amount of money.
  money(isValue: true, accepts: _isMoneyNotNegative, toSend: _plainNumber, shown: _asMoney),

  /// A date.
  date(isValue: true, shown: _asDay),

  /// One of the column's own choices (redix-api #196, D4).
  list(isValue: true),

  /// «نعم أو لا», on or off: kept as [ProjectColumn.on] when on, nothing when off (redix-api #211 D9).
  toggle(isValue: true),

  /// The entry's date, which every table has (R7).
  entryDate(shown: _asDay),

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

  const ColumnHolds({this.isValue = false, this.accepts = _anything, this.toSend = _asTyped, this.shown = _asTyped});

  /// True for what an entry keeps under the column's key, which a project may hold more than once; false for a fact with a place of its own in the entry, one
  /// column of each per project (G4, redix-api #225 row 647).
  final bool isValue;

  /// Whether an entry may give it [typed], as the API's structure.Accepts takes a value (FR-41, redix-api #107 R2): a number or money not negative with at most
  /// two decimals; a text no longer than the API's columnValueMaxLength; anything else, which its picker gives.
  final bool Function(String typed) accepts;

  /// What the API is sent for [typed]: a number in Western digits with no separators, anything else as it is.
  final String Function(String typed) toSend;

  /// A kept value as the app writes it: a date as a day, money as money, anything else as kept.
  final String Function(String kept) shown;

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
        [for (final choice in json.list('choices')) ColumnChoice.fromJson(choice as Map<String, dynamic>)],
      );


  ProjectColumn._(this.id, this.key, this.name, this.holds, this.choices);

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

  /// A list column's choices, a stopped one included, in order; empty for any other.
  final List<ColumnChoice> choices;


  /// The choices an entry is offered, its own [chosen] one among them though it is stopped (redix-api #193, D4).
  List<ColumnChoice> offeredTo(String chosen) => choices.where((choice) => choice.isOffered || choice.id == chosen).toList();}

bool _anything(String typed) => true;

String _asTyped(String typed) => typed;

bool _fitsColumn(String typed) => !config.isTooLong(typed, Limit.columnValue);

bool _isMoneyNotNegative(String typed) => isMoney(typed) && parseNumber(typed) >= 0;

/// A number or money column's value as it is sent and typed again: two decimals, as 1500.00 (the owner, 28 Dec 2026).
String _plainNumber(String typed) => parseNumber(typed).isNaN ? typed : parseNumber(typed).toStringAsFixed(2);

String _asNumber(String kept) => formatNumber(parseNumber(kept));

String _asDay(String kept) => formatDate(DateTime.parse(kept));

String _asMoney(String kept) => formatMoney(parseNumber(kept));

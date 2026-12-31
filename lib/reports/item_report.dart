// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../structure/built_in.dart';
import '../structure/side.dart';
import '../structure/item_table_kind.dart';
import '../structure/column_holds.dart';
import '../words/words.dart';

/// A column a table of an item's report prints, its name and what it holds (redix-api #129, R1).
class ReportColumn {
  /// A column as the API answers it.
  ReportColumn.fromJson(Map<String, dynamic> json) : name = json['name'] as String, holds = ColumnHolds.values.byName(json['holds'] as String);

  /// Its name.
  final String name;

  /// What it holds, which says how its values show: «الوصف» is the row's title.
  final ColumnHolds holds;
}

/// One entry in an item's report: a purchase, a payment or revenue.
class ItemEntryRow {
  /// A row as the API answers it.
  ItemEntryRow.fromJson(Map<String, dynamic> json)
    : entryId = json['entryId'] as String,
      date = DateTime.parse(json['date'] as String),
      amount = (json['amount'] as num).toDouble(),
      values = (json['values'] as List<dynamic>).cast<String>();

  /// The entry.
  final String entryId;

  /// Its date.
  final DateTime date;

  /// Its amount, as it counts: below zero when its movement takes money out.
  final double amount;

  /// What it shows under each of its table's columns, in their order (redix-api #129, R1).
  final List<String> values;
}

/// One table with its entries: what was spent or came in, or a contract's payments.
class TableReport {
  /// A table as the API answers it.
  TableReport.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = ItemTableKind.values.byName(json['kind'] as String),
      name = json['name'] as String,
      total = (json['total'] as num).toDouble(),
      share = (json['share'] as num).toDouble(),
      value = (json['value'] as num).toDouble(),
      hasNoValue = json['hasNoValue'] as bool,
      paid = (json['paid'] as num).toDouble(),
      remaining = (json['remaining'] as num).toDouble(),
      isOverrun = json['isOverrun'] as bool,
      partner = switch (json['partner']) {
        final Map<String, dynamic> partner => PartnerShare.fromJson(partner),
        _ => const PartnerShare.none(),
      },
      columns = [for (final column in json['columns'] as List<dynamic>) ReportColumn.fromJson(column as Map<String, dynamic>)],
      rows = [for (final row in json['rows'] as List<dynamic>) ItemEntryRow.fromJson(row as Map<String, dynamic>)];

  /// The table.
  final String id;

  /// What it is.
  final ItemTableKind kind;

  /// Its name.
  final String name;

  /// Its entries, what counts in the item.
  final double total;

  /// Its total's share of its item's, in percent, as the API reckons it for every door (redix-api #225 row 606).
  final double share;

  /// What a contract is worth.
  final double value;

  /// True when a contract has no fixed value.
  final bool hasNoValue;

  /// What was paid inside a contract.
  final double paid;

  /// A contract's value less that.
  final double remaining;

  /// True when more was paid than a contract is worth.
  final bool isOverrun;

  /// What a partner's table in توزيعات الأرباح says of them; none for any other table.
  final PartnerShare partner;

  /// The columns it prints, in their order (redix-api #129, R1).
  final List<ReportColumn> columns;

  /// Each entry.
  final List<ItemEntryRow> rows;

  /// What a contract's says under its name, in [words]: its value, or that it is open, what was paid and, but for an open value, what remains (R32).
  String contractLineIn(Words words) => partsLine([
    labelled(words.reportsContractValue, hasNoValue ? words.reportsValueNotSet : formatMoney(value)),
    labelled(words.reportsPaid, formatMoney(paid)),
    if (!hasNoValue) labelled(words.reportsRemaining, formatMoney(remaining)),
  ]);
}

/// What a partner's table in توزيعات الأرباح says of them (UC-040, redix-api #226 A13): every figure the API's, of the whole capital whoever reads it.
class PartnerShare {
  /// A partner's figures as the API answers them.
  PartnerShare.fromJson(Map<String, dynamic> json)
    : capital = (json['capital'] as num).toDouble(),
      share = (json['share'] as num).toDouble(),
      rate = (json['rate'] as num).toDouble(),
      profit = (json['profit'] as num).toDouble(),
      due = (json['due'] as num).toDouble(),
      remaining = (json['remaining'] as num).toDouble(),
      isOverdrawn = json['isOverdrawn'] as bool;

  /// No partner.
  const PartnerShare.none() : capital = 0, share = 0, rate = 0, profit = 0, due = 0, remaining = 0, isOverdrawn = false;

  /// What their table in رأس المال holds.
  final double capital;

  /// Its share of the whole capital, in percent to ten decimals.
  final double share;

  /// The profit rate: the net profit's share of the whole capital, in percent.
  final double rate;

  /// Their profit: the capital times the net profit over the whole capital.
  final double profit;

  /// Their capital and their profit.
  final double due;

  /// What is due less what they took out; below zero when they took more (D3).
  final double remaining;

  /// True when they took more than is due to them.
  final bool isOverdrawn;
}

/// Everything spent on one item (UC-050).
class ItemReportFigures {
  /// A report as the API answers it.
  ItemReportFigures.fromJson(Map<String, dynamic> json)
    : itemId = json['itemId'] as String,
      itemName = json['itemName'] as String,
      side = Side.values.byName(json['side'] as String),
      categoryName = json['categoryName'] as String,
      categoryHoldsOthers = json['categoryHoldsOthers'] as bool,
      total = (json['total'] as num).toDouble(),
      showsTablePercentages = json['showsTablePercentages'] as bool,
      builtIn = BuiltIn.values.byName(json['builtIn'] as String),
      tables = [for (final table in json['tables'] as List<dynamic>) TableReport.fromJson(table as Map<String, dynamic>)];

  /// Nothing yet.
  ItemReportFigures.none() : itemId = '', itemName = '', side = Side.expenses, categoryName = '', categoryHoldsOthers = false, total = 0, showsTablePercentages = false, builtIn = BuiltIn.none, tables = const [];

  /// The item's id.
  final String itemId;

  /// The item's name, as the API names it to the reader: a built-in item's by its word in their language (findings row 660).
  final String itemName;

  /// The side it is on, whose permission entering into it needs (redix-api #228).
  final Side side;

  /// Its category.
  final String categoryName;

  /// Whether its category holds other items too: one holding this item alone is this item, and the screen names no category (UC-050, the owner 8 Dec 2026).
  final bool categoryHoldsOthers;

  /// Everything in its tables.
  final double total;

  /// Whether it shows each table's share of that, as the built-in رأس المال does (AC-46.9, redix-api #226 D11).
  final bool showsTablePercentages;

  /// Which built-in item it is, if any.
  final BuiltIn builtIn;

  /// Its tables, in their order.
  final List<TableReport> tables;

  /// Whether it holds one table of entries, which is then the item itself: its rows show under the item's total, with no card repeating the item's name and
  /// total (UC-050, the owner 8 Dec 2026). A contract's card says its value, paid and remaining, which the item's total does not, so a contract keeps it, and a
  /// built-in item's tables are its partners, each card saying whose share it is (redix-api #226).
  bool get holdsOneTable => tables.length == 1 && tables.single.kind != ItemTableKind.contract && builtIn == BuiltIn.none;
}

/// The report of one item of a project.
class ItemReport extends ApiObject<ItemReportFigures> {
  /// The report of the item [itemId] in the project [projectId], seen through [session].
  ItemReport(Session session, String address)
    : super(session, address, 'reports', (json) => ItemReportFigures.fromJson(json! as Map<String, dynamic>), ItemReportFigures.none());
}

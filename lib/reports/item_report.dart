// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_object.dart';
import '../auth/session.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../structure/item_table_kind.dart';
import '../structure/project_column.dart';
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

/// One purchase or payment in an item's report.
class ItemEntryRow {
  /// A row as the API answers it.
  ItemEntryRow.fromJson(Map<String, dynamic> json)
    : entryId = json['entryId'] as String,
      date = DateTime.parse(json['date'] as String),
      amount = (json['amount'] as num).toDouble(),
      values = (json['values'] as List<dynamic>).cast<String>();

  /// The entry.
  final String entryId;

  /// The day it was paid.
  final DateTime date;

  /// What was paid.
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
      value = (json['value'] as num).toDouble(),
      isOpenValue = json['isOpenValue'] as bool,
      paid = (json['paid'] as num).toDouble(),
      remaining = (json['remaining'] as num).toDouble(),
      isOverrun = json['isOverrun'] as bool,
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

  /// What a contract is worth.
  final double value;

  /// True when a contract has no fixed value.
  final bool isOpenValue;

  /// What was paid inside a contract.
  final double paid;

  /// A contract's value less that.
  final double remaining;

  /// True when more was paid than a contract is worth.
  final bool isOverrun;

  /// The columns it prints, in their order (redix-api #129, R1).
  final List<ReportColumn> columns;

  /// Each entry.
  final List<ItemEntryRow> rows;

  /// What a contract's says under its name, in [words]: its value, or that it is open, what was paid and, but for an open value, what remains (R32).
  String contractLineIn(Words words) => partsLine([
    '${words.reportsContractValue}: ${isOpenValue ? words.reportsOpenValue : formatMoney(value)}',
    '${words.reportsPaid}: ${formatMoney(paid)}',
    if (!isOpenValue) '${words.reportsRemaining}: ${formatMoney(remaining)}',
  ]);
}

/// Everything spent on one item (UC-050).
class ItemReportFigures {
  /// A report as the API answers it.
  ItemReportFigures.fromJson(Map<String, dynamic> json)
    : itemName = json['itemName'] as String,
      categoryName = json['categoryName'] as String,
      total = (json['total'] as num).toDouble(),
      showsTablePercentages = json['showsTablePercentages'] as bool,
      tables = [for (final table in json['tables'] as List<dynamic>) TableReport.fromJson(table as Map<String, dynamic>)];

  /// Nothing yet.
  ItemReportFigures.none() : itemName = '', categoryName = '', total = 0, showsTablePercentages = false, tables = const [];

  /// The item's name.
  final String itemName;

  /// Its category.
  final String categoryName;

  /// Everything in its tables.
  final double total;

  /// Whether it calculates each table's share of that (AC-46.9).
  final bool showsTablePercentages;

  /// Its tables, in their order.
  final List<TableReport> tables;
}

/// The report of one item of a project.
class ItemReport extends ApiObject<ItemReportFigures> {
  /// The report of the item [itemId] in the project [projectId], seen through [session].
  ItemReport(Session session, String address)
    : super(session, address, 'reports', (json) => ItemReportFigures.fromJson(json! as Map<String, dynamic>), ItemReportFigures.none());
}

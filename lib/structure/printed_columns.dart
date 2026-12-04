// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../entries/movement_type.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../words/words.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// A set's columns as a report prints them (redix-api #193, R55): an amount added and one taken out, before any entry is.
class PrintedColumns extends StatelessWidget {
  /// The table of the printed ones of [columns], its entries dated [today].
  const PrintedColumns({super.key, required this.columns, required this.today});

  /// The set's columns, in order.
  final List<SetColumn> columns;

  /// The date of its entries.
  final DateTime today;

  /// The amount of each of its entries.
  static const _amount = 100.0;

  String _sample(SetColumn column, MovementType movement, Words words) => switch (column.holds) {
    ColumnHolds.entryDate => formatDate(today),
    ColumnHolds.movement => words.text(movement.wordKey),
    ColumnHolds.entryAmount => formatMoney(movement.kept(_amount)),
    _ => '…',
  };

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final printed = columns.where((column) => column.showInReports);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(words.columnsAsPrinted, key: SetColumnsScreen.printedTitleKey, style: Theme.of(context).textTheme.titleSmall),
        SingleChildScrollView(
          key: SetColumnsScreen.printedKey,
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 8,
            columns: [for (final column in printed) DataColumn(label: Text(column.name, key: SetColumnsScreen.printedHeadKey(column.id)))],
            rows: [
              for (final movement in MovementType.choices)
                DataRow(
                  cells: [for (final column in printed) DataCell(Text(_sample(column, movement, words), key: SetColumnsScreen.printedCellKey(movement, column.id)))],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

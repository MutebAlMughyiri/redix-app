// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../suppliers/suppliers.dart';
import '../ui/change_dialog.dart';
import 'category.dart';
import 'column_sets.dart';
import 'table_fields.dart';
import 'typed_table.dart';

/// Asks for one table of an item, a new one or one changed (redix-api #193, R22 to R24).
class TableDialog extends StatefulWidget {
  /// The dialog [title] asking for the [table] of [item], in [project], on one of [sets], a contract with one of [suppliers]. The [saveLabel] button calls [onSave] with it.
  const TableDialog({super.key, required this.title, required this.saveLabel, required this.table, required this.item, required this.project, required this.sets, required this.suppliers, required this.onSave});

  /// The dialog's title.
  final String title;

  /// The word on the button that saves.
  final String saveLabel;

  /// The table it starts from, which is the dialog's from then on.
  final TypedTable table;

  /// Its item.
  final Item item;

  /// The project.
  final Project project;

  /// The project's column sets.
  final ColumnSets sets;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  /// Sends the table, answering an empty string once saved, otherwise the word key of the refusal.
  final Future<String> Function(TypedTable table) onSave;

  @override
  State<TableDialog> createState() => _TableDialogState();
}

class _TableDialogState extends State<TableDialog> {
  @override
  void dispose() {
    widget.table.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeDialog(
    title: widget.title,
    saveLabel: widget.saveLabel,
    onSave: () => widget.onSave(widget.table),
    children: [
      TableFields(at: 0, table: widget.table, type: widget.item.type, itemName: widget.item.name, project: widget.project, sets: widget.sets, suppliers: widget.suppliers),
    ],
  );
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../suppliers/supplier_picker.dart';
import '../suppliers/suppliers.dart';
import '../ui/change_dialog.dart';
import '../ui/entry_field.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'item_tables.dart';
import 'columns_screen.dart';
import 'project_column.dart';
import 'project_columns.dart';
import 'typed_table.dart';

/// New table, or a table's Edit, as the web's popup asks it (redix-api #196 R3, R5, R7, R8): its name, the item's while it is empty (R30); for an expense item's,
/// whether it is a contract, gray for whoever does not keep the settings (D29), and a contract's contractor, whether its value is open, and its value; then the project's
/// columns in their one order, each in the table or not and required or not - the five fixed ones in it and locked, the four besides the description required and
/// locked -, and the way to Columns for one missing. A Save that takes values from entries says so first, and saves when pressed again (G1).
class TableDialog extends StatefulWidget {
  /// The dialog [title] asking for the [table] [tableId] of [item], empty for a new one, in [project], ticking [columns], a contract with one of [suppliers]; Save calls
  /// [onSave] with it.
  const TableDialog({
    super.key,
    required this.title,
    required this.table,
    required this.tableId,
    required this.item,
    required this.project,
    required this.columns,
    required this.suppliers,
    required this.onSave,
  });

  /// The dialog's title.
  final String title;

  /// The table it starts from, which is the dialog's from then on.
  final TypedTable table;

  /// The id of the table changed; empty for a new one.
  final String tableId;

  /// Its item.
  final Item item;

  /// The project.
  final Project project;

  /// The project's columns.
  final ProjectColumns columns;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  /// Sends the table, answering an empty string once saved, otherwise the word key of the refusal.
  final Future<String> Function(TypedTable table) onSave;

  /// The table's name.
  static const nameKey = Key('table.name');

  /// The tick that makes it a contract.
  static const contractKey = Key('table.contract');

  /// A contract's contractor.
  static const contractorKey = Key('table.contractor');

  /// Whether a contract's value is open.
  static const openValueKey = Key('table.openValue');

  /// A contract's value.
  static const valueKey = Key('table.value');

  /// The heading over the project's columns.
  static const columnsKey = Key('table.columns');

  /// The row of the column [id].
  static Key columnKey(String id) => Key('table.column.$id');

  /// Whether the table has the column [id].
  static Key inTableKey(String id) => Key('table.column.$id.in');

  /// Whether the table's entries must give the column [id].
  static Key requiredKey(String id) => Key('table.column.$id.required');

  /// The way to Columns, for a column missing.
  static const missingColumnKey = Key('table.missingColumn');

  /// Opens the dialog of [item]'s table [tableId] among its [tables], or New table when that is empty, in [project], ticking [columns], a contract with one of
  /// [suppliers]: a new one starts on the columns the API offers it first (G10, G11). Once saved, [categories] is read again, whose items show their tables.
  static Future<void> ask(
    BuildContext context, {
    required String tableId,
    required Item item,
    required ItemTables tables,
    required Categories categories,
    required Project project,
    required ProjectColumns columns,
    required Suppliers suppliers,
  }) async {
    final words = Words.of(context);
    final ItemTable held;
    final TypedTable typed;
    if (tableId.isEmpty) {
      held = ItemTable.none();
      typed = TypedTable.first(await tables.newTicks());
    } else {
      await tables.load();
      held = tables.all.firstWhere((table) => table.id == tableId, orElse: ItemTable.none);
      typed = TypedTable.of(held);
    }
    Future<String> saved(TypedTable typed) async {
      final refusal = await (tableId.isEmpty ? tables.add(typed, columns.all) : tables.edit(held, typed, columns.all));
      await categories.load();
      return refusal;
    }

    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (_) => TableDialog(
          title: tableId.isEmpty ? words.tablesNew : words.tablesEdit,
          table: typed,
          tableId: tableId,
          item: item,
          project: project,
          columns: columns,
          suppliers: suppliers,
          onSave: saved,
        ),
      );
    }
  }

  @override
  State<TableDialog> createState() => _TableDialogState();
}

class _TableDialogState extends State<TableDialog> {
  var _warned = false;

  @override
  void initState() {
    super.initState();
    widget.columns.loadOnOpen();
  }

  @override
  void dispose() {
    widget.table.dispose();
    super.dispose();
  }

  /// What the values unticked take from this table's entries, one line a column holding some (G1).
  Future<List<String>> _untickWarnings(Words words) async {
    final warnings = <String>[];
    for (final column in widget.table.untickedValues(widget.columns.all)) {
      final entries = (await widget.columns.useOf(column, tableId: widget.tableId)).entries;
      if (entries > 0) {
        warnings.add(words.tablesUntickWarning.fill([column.name, '$entries']));
      }
    }
    return warnings;
  }

  /// Saves the table, or, the first time a value unticked would leave entries, says so and waits for Save again.
  Future<String> _save(Words words) async {
    final warnings = _warned ? const <String>[] : await _untickWarnings(words);
    _warned = warnings.isNotEmpty;
    return warnings.isEmpty ? widget.onSave(widget.table) : warnings.join('\n');
  }

  Future<void> _pickContractor() async {
    final picked = await SupplierPicker.show(context, widget.project, widget.suppliers);
    if (picked.id.isNotEmpty && mounted) {
      setState(() {
        widget.table.contractorId = picked.id;
        widget.table.contractorName = picked.name;
      });
    }
  }

  List<Widget> _contract(Words words) => [
    PickerField(key: TableDialog.contractorKey, label: words.contractsContractor, value: widget.table.contractorName, onTap: _pickContractor),
    SwitchListTile(
      key: TableDialog.openValueKey,
      contentPadding: EdgeInsets.zero,
      title: Text(words.contractsOpenValue, key: TableDialog.openValueKey.title),
      value: widget.table.isOpenValue,
      onChanged: (isOpenValue) => setState(() => widget.table.isOpenValue = isOpenValue),
    ),
    if (!widget.table.isOpenValue) entryField(key: TableDialog.valueKey, controller: widget.table.value, label: words.contractsContractValue, isNumber: true),
  ];

  Widget _columnRow(ProjectColumn column, Words words) {
    final table = widget.table;
    final key = TableDialog.columnKey(column.id);
    return Row(
      key: key,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(column.name, key: key.title),
              Text(words.text(column.holds.wordKey), key: key.subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Checkbox(
          key: TableDialog.inTableKey(column.id),
          value: table.has(column),
          onChanged: column.holds.isFixed ? null : (isIn) => setState(() => table.tick(column, isIn: isIn ?? false)),
        ),
        Checkbox(
          key: TableDialog.requiredKey(column.id),
          value: table.requires(column),
          onChanged: column.holds.isAlwaysRequired || !table.has(column) ? null : (isRequired) => setState(() => table.require(column, isRequired: isRequired ?? false)),
        ),
      ],
    );
  }

  Widget _columns(Words words) {
    final heading = Theme.of(context).textTheme.titleSmall;
    final small = Theme.of(context).textTheme.bodySmall;
    return ListenableBuilder(
      listenable: widget.columns,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: TableDialog.columnsKey,
            children: [
              Expanded(child: Text(words.columnsTitle, key: TableDialog.columnsKey.title, style: heading)),
              Flexible(child: Text(words.tablesInTable, key: TableDialog.columnsKey.label, style: small, textAlign: TextAlign.center)),
              const SizedBox(width: 8),
              Flexible(child: Text(words.columnsRequired, key: TableDialog.columnsKey.subtitle, style: small, textAlign: TextAlign.center)),
            ],
          ),
          for (final column in widget.columns.all) _columnRow(column, words),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: TableDialog.missingColumnKey,
              onPressed: () {
                Navigator.of(context).pop();
                context.push(ColumnsScreen.pathOf(widget.project.id), extra: widget.project);
              },
              child: Text(words.tablesMissingColumn, key: TableDialog.missingColumnKey.label),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final table = widget.table;
    return ChangeDialog(
      title: widget.title,
      saveLabel: words.categoriesSave,
      onSave: () => _save(words),
      children: [
        TextField(
          key: TableDialog.nameKey,
          controller: table.name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.tablesName, hintText: widget.item.name),
        ),
        if (widget.item.type == ItemType.expenses)
          CheckboxListTile(
            key: TableDialog.contractKey,
            contentPadding: EdgeInsets.zero,
            title: Text(words.tablesIsContract, key: TableDialog.contractKey.title),
            value: table.isContract,
            onChanged: widget.project.mayManageSettings ? (_) => setState(() => table.isContract = !table.isContract) : null,
          ),
        if (table.isContract) ..._contract(words),
        const SizedBox(height: 12),
        _columns(words),
      ],
    );
  }
}

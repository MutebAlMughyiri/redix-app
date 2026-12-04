// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../suppliers/supplier_picker.dart';
import '../suppliers/suppliers.dart';
import '../ui/entry_field.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../words/words.dart';
import 'category.dart';
import 'column_sets.dart';
import 'set_choice.dart';
import 'typed_table.dart';

/// The fields of a table, the same wherever one is asked (redix-api #193, R21 to R24): the tick that makes an expense item's a contract, gray for whoever does not keep the
/// settings (D29), then its name and columns, or a contract's contractor, value and columns.
class TableFields extends StatefulWidget {
  /// The fields of [table], the one at [at] of its form, of an item of [type] named [itemName], in [project], on one of [sets], a contract with one of [suppliers].
  const TableFields({super.key, required this.at, required this.table, required this.type, required this.itemName, required this.project, required this.sets, required this.suppliers});

  /// Its place in its form.
  final int at;

  /// The table typed.
  final TypedTable table;

  /// What its item is for.
  final ItemType type;

  /// Its item's name, which a table without a name shows.
  final String itemName;

  /// The project.
  final Project project;

  /// The project's column sets.
  final ColumnSets sets;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  /// The tick of the table at [at] that makes it a contract.
  static Key contractKey(int at) => Key('table.$at.contract');

  /// The name of the table at [at].
  static Key nameKey(int at) => Key('table.$at.name');

  /// The contractor of the table at [at].
  static Key contractorKey(int at) => Key('table.$at.contractor');

  /// Whether the contract at [at] is of open value.
  static Key openValueKey(int at) => Key('table.$at.openValue');

  /// The value of the contract at [at].
  static Key valueKey(int at) => Key('table.$at.value');

  /// The columns of the table at [at].
  static Key setKey(int at) => Key('table.$at.set');

  /// The column set [id] among those of the table at [at].
  static Key setOptionKey(int at, String id) => Key('table.$at.set.$id');

  @override
  State<TableFields> createState() => _TableFieldsState();
}

class _TableFieldsState extends State<TableFields> {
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
    PickerField(key: TableFields.contractorKey(widget.at), label: words.contractsContractor, value: widget.table.contractorName, onTap: _pickContractor),
    SwitchListTile(
      key: TableFields.openValueKey(widget.at),
      contentPadding: EdgeInsets.zero,
      title: Text(words.contractsOpenValue, key: TableFields.openValueKey(widget.at).title),
      value: widget.table.isOpenValue,
      onChanged: (isOpenValue) => setState(() => widget.table.isOpenValue = isOpenValue),
    ),
    if (!widget.table.isOpenValue) entryField(key: TableFields.valueKey(widget.at), controller: widget.table.value, label: words.contractsContractValue, isNumber: true),
  ];

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final table = widget.table;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (widget.type == ItemType.expenses)
          CheckboxListTile(
            key: TableFields.contractKey(widget.at),
            contentPadding: EdgeInsets.zero,
            title: Text(words.tablesIsContract, key: TableFields.contractKey(widget.at).title),
            value: table.isContract,
            onChanged: widget.project.mayManageSettings ? (_) => setState(() => table.tick(widget.sets, widget.type, isContract: !table.isContract)) : null,
          ),
        if (table.isContract)
          ..._contract(words)
        else
          TextField(
            key: TableFields.nameKey(widget.at),
            controller: table.name,
            decoration: InputDecoration(labelText: words.tablesName, hintText: widget.itemName),
          ),
        SetChoice(
          key: TableFields.setKey(widget.at),
          optionKey: (id) => TableFields.setOptionKey(widget.at, id),
          project: widget.project,
          sets: widget.sets,
          chosen: table.setId,
          offeredName: () => table.isContract || table.name.text.trim().isEmpty ? widget.itemName : table.name.text,
          onChanged: (id) => setState(() => table.setId = id),
        ),
      ],
    );
  }
}

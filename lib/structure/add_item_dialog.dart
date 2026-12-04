// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../suppliers/suppliers.dart';
import '../ui/change_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'column_sets.dart';
import 'side_choice.dart';
import 'table_fields.dart';
import 'typed_table.dart';

/// Asks for a new item: its name, its side when it stands alone, and any number of tables, each with its name and columns, or a contract's contractor and value (redix-api #193,
/// R21 to R24). Each starts on the set the newest table of its kind uses (D25).
class AddItemDialog extends StatefulWidget {
  /// The dialog adding an item of [project] through [categories], its tables on [sets] and their contractors among [suppliers]: to the category [categoryId], of its side, revenue
  /// when [isRevenue]; or standing alone, of either side, when that is empty.
  const AddItemDialog({super.key, required this.categoryId, required this.isRevenue, required this.project, required this.categories, required this.sets, required this.suppliers});

  /// The category the item joins; empty for one standing alone.
  final String categoryId;

  /// The side it starts from.
  final bool isRevenue;

  /// The project.
  final Project project;

  /// The way to add it.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _name = TextEditingController();
  late var _type = widget.isRevenue ? ItemType.revenue : ItemType.expenses;
  late final _tables = [_newTable()];

  TypedTable _newTable() => TypedTable.first(widget.sets, _type);

  @override
  void dispose() {
    _name.dispose();
    for (final table in _tables) {
      table.dispose();
    }
    super.dispose();
  }

  /// Turns the item to the other side, whose tables are no contracts' on the revenue, each on the set such a table is offered first.
  void _turn({required bool isRevenue}) => setState(() {
    _type = isRevenue ? ItemType.revenue : ItemType.expenses;
    for (final table in _tables) {
      table.tick(widget.sets, _type, isContract: table.isContract && !isRevenue);
    }
  });

  Widget _table(int at, Words words) => Card.outlined(
    key: CategoriesScreen.newTableKey(at),
    margin: const EdgeInsets.only(top: 8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(words.tablesNumbered.fill(['${at + 1}']), key: CategoriesScreen.newTableKey(at).title, style: Theme.of(context).textTheme.titleSmall)),
              IconButton(
                key: CategoriesScreen.removeTableKey(at),
                icon: Icon(Icons.close, key: CategoriesScreen.removeTableKey(at).icon),
                tooltip: words.swipeRemove,
                onPressed: () => setState(() => _tables.removeAt(at)),
              ),
            ],
          ),
          ListenableBuilder(
            key: ObjectKey(_tables[at]),
            listenable: _name,
            builder: (context, _) =>
                TableFields(at: at, table: _tables[at], type: _type, itemName: _name.text.trim(), project: widget.project, sets: widget.sets, suppliers: widget.suppliers),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.categoriesAddItem,
      saveLabel: words.categoriesAddItem,
      onSave: () => widget.categories.addItem(_name.text, _type, categoryId: widget.categoryId, tables: _tables),
      children: [
        TextField(
          key: OneFieldDialog.fieldKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.categoriesItemName),
        ),
        const SizedBox(height: 16),
        if (widget.categoryId.isEmpty) SideChoice(isRevenue: _type.isRevenue, onChanged: (isRevenue) => _turn(isRevenue: isRevenue)),
        Text(words.reportsTables, key: CategoriesScreen.tablesHeadingKey, style: Theme.of(context).textTheme.titleSmall),
        for (var at = 0; at < _tables.length; at++) _table(at, words),
        TextButton.icon(
          key: CategoriesScreen.addTableKey,
          icon: Icon(Icons.add, key: CategoriesScreen.addTableKey.icon),
          label: Text(words.tablesAdd, key: CategoriesScreen.addTableKey.label),
          onPressed: () => setState(() => _tables.add(_newTable())),
        ),
      ],
    );
  }
}

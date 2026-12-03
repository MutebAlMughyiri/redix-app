// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_sets_choice.dart';
import 'item_type_choice.dart';

/// Asks for a new item's name, its type, which is set once (FR-38), and the column sets its type needs, each on the set the newest item of its type uses (redix-api #193, R11, G11).
class AddItemDialog extends StatefulWidget {
  /// The dialog adding an item through [categories], with [sets] to choose among: to the category [categoryId], of its side, starting from [type]; or standing alone, of either
  /// side, when that is empty.
  const AddItemDialog({super.key, required this.categoryId, required this.type, required this.categories, required this.sets});

  /// The category the item joins; empty for one standing alone.
  final String categoryId;

  /// The type it starts from.
  final ItemType type;

  /// The way to add it.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _name = TextEditingController();
  late var _type = widget.type;
  late var _sets = widget.sets.firstFor(_type);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.categoriesAddItem,
      saveLabel: words.categoriesAddItem,
      onSave: () => widget.categories.addItem(_name.text, _type, categoryId: widget.categoryId, sets: _sets),
      children: [
        TextField(
          key: OneFieldDialog.fieldKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.categoriesItemName),
        ),
        const SizedBox(height: 16),
        ItemTypeChoice(
          value: _type,
          isOfOneSide: widget.categoryId.isNotEmpty,
          onChanged: (type) => setState(() {
            _type = type;
            _sets = widget.sets.firstFor(type);
          }),
        ),
        ItemSetsChoice(sets: widget.sets, chosen: _sets, asksTables: _type.hasTables, asksContracts: _type.takesContracts, onChanged: (sets) => setState(() => _sets = sets)),
      ],
    );
  }
}

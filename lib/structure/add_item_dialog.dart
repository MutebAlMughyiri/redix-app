// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'category_choice.dart';
import 'side_choice.dart';

/// New item, as the web's popup asks it (redix-api #196 R1, R5): its name, its side, and its main category among those of its side, or none, so it stands alone. It is
/// made with no table; each is added on Items.
class AddItemDialog extends StatefulWidget {
  /// The dialog adding an item through [categories].
  const AddItemDialog({super.key, required this.categories});

  /// The way to add it.
  final Categories categories;

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _name = TextEditingController();
  var _type = ItemType.expenses;
  var _categoryId = '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.itemsNew,
      saveLabel: words.columnsSave,
      onSave: () => widget.categories.addItem(_name.text, _type, categoryId: _categoryId),
      children: [
        TextField(key: OneFieldDialog.fieldKey, controller: _name, autofocus: true, decoration: InputDecoration(labelText: words.categoriesItemName)),
        const SizedBox(height: 16),
        SideChoice(
          isRevenue: _type.isRevenue,
          onChanged: (isRevenue) => setState(() {
            _type = isRevenue ? ItemType.revenue : ItemType.expenses;
            _categoryId = '';
          }),
        ),
        const SizedBox(height: 16),
        CategoryChoice(categories: widget.categories, isRevenue: _type.isRevenue, chosen: _categoryId, onChanged: (id) => setState(() => _categoryId = id)),
      ],
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_sets_choice.dart';
import 'item_type_choice.dart';

/// Asks what an item is for now, starting from what it is, one in a main category of its side alone (redix-api #193, R19), and the column sets that needs and the item has none of. The API refuses it once the item has entries, and the dialog
/// says so.
class ChangeItemTypeDialog extends StatefulWidget {
  /// The dialog changing [item] through [categories], with [sets] to choose among.
  const ChangeItemTypeDialog({super.key, required this.item, required this.categories, required this.sets});

  /// The item to change.
  final Item item;

  /// The way to change it.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  @override
  State<ChangeItemTypeDialog> createState() => _ChangeItemTypeDialogState();
}

class _ChangeItemTypeDialogState extends State<ChangeItemTypeDialog> {
  late var _type = widget.item.type;
  late var _sets = widget.sets.firstFor(_type);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final held = widget.item.sets;
    return ChangeDialog(
      title: words.categoriesChangeType,
      saveLabel: words.categoriesSave,
      onSave: () => widget.categories.changeItemType(widget.item, _type, _sets),
      children: [
        ItemTypeChoice(
          value: _type,
          isOfOneSide: widget.categories.categoryIdOf(widget.item.id).isNotEmpty,
          onChanged: (type) => setState(() {
            _type = type;
            _sets = widget.sets.firstFor(type);
          }),
        ),
        ItemSetsChoice(
          sets: widget.sets,
          chosen: _sets,
          asksTables: _type.hasTables && held.setId.isEmpty,
          asksContracts: _type.takesContracts && held.contractsSetId.isEmpty,
          onChanged: (sets) => setState(() => _sets = sets),
        ),
      ],
    );
  }
}

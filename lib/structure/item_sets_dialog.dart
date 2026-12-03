// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_sets_choice.dart';

/// Asks which column sets an item points at, starting from those it does (redix-api #193, R11). Its entries keep every value (G3).
class ItemSetsDialog extends StatefulWidget {
  /// The dialog changing [item] through [categories], with [sets] to choose among.
  const ItemSetsDialog({super.key, required this.item, required this.categories, required this.sets});

  /// The item to change.
  final Item item;

  /// The way to change it.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  @override
  State<ItemSetsDialog> createState() => _ItemSetsDialogState();
}

class _ItemSetsDialogState extends State<ItemSetsDialog> {
  late var _sets = widget.item.sets;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final held = widget.item.sets;
    return ChangeDialog(
      title: words.columnSetsTitle,
      saveLabel: words.categoriesSave,
      onSave: () => widget.categories.chooseSets(widget.item, _sets),
      children: [
        ItemSetsChoice(
          sets: widget.sets,
          chosen: _sets,
          asksTables: held.setId.isNotEmpty,
          asksContracts: held.contractsSetId.isNotEmpty,
          onChanged: (sets) => setState(() => _sets = sets),
        ),
      ],
    );
  }
}

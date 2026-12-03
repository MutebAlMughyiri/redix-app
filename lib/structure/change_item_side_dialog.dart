// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'side_choice.dart';

/// Asks which side of the summary an item is on, starting from its own (redix-api #193, R21). The API refuses it once something is recorded in the item, and the dialog says so.
class ChangeItemSideDialog extends StatefulWidget {
  /// The dialog changing [item] through [categories].
  const ChangeItemSideDialog({super.key, required this.item, required this.categories});

  /// The item to change.
  final Item item;

  /// The way to change it.
  final Categories categories;

  @override
  State<ChangeItemSideDialog> createState() => _ChangeItemSideDialogState();
}

class _ChangeItemSideDialogState extends State<ChangeItemSideDialog> {
  late var _isRevenue = widget.item.type.isRevenue;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.categoriesChangeSide,
      saveLabel: words.categoriesSave,
      onSave: () => widget.categories.changeItemSide(widget.item, isRevenue: _isRevenue),
      children: [SideChoice(isRevenue: _isRevenue, onChanged: (isRevenue) => setState(() => _isRevenue = isRevenue))],
    );
  }
}

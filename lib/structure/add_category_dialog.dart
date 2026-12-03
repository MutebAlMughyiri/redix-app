// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/one_field_dialog.dart';
import '../words/words.dart';
import 'categories.dart';
import 'side_choice.dart';

/// Asks for a new category's name and its side, expenses or revenue, which never changes (redix-api #193, R19, D19).
class AddCategoryDialog extends StatefulWidget {
  /// The dialog adding a category through [categories].
  const AddCategoryDialog({super.key, required this.categories});

  /// The way to add it.
  final Categories categories;

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  var _isRevenue = false;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return OneFieldDialog(
      title: words.categoriesNew,
      label: words.categoriesCategoryName,
      saveLabel: words.categoriesNew,
      onSave: (name) => widget.categories.addCategory(name, isRevenue: _isRevenue),
      below: [
        const SizedBox(height: 16),
        SideChoice(isRevenue: _isRevenue, onChanged: (isRevenue) => setState(() => _isRevenue = isRevenue)),
      ],
    );
  }
}

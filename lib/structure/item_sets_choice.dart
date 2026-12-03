// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'column_sets.dart';

/// The column sets an item points at (redix-api #193, R11): the set of its tables and the set of its contracts, each chosen among the project's, where the dialog asks it.
class ItemSetsChoice extends StatelessWidget {
  /// The choice standing at [chosen], among [sets], of the tables' set when [asksTables] and the contracts' when [asksContracts], calling [onChanged] with another.
  const ItemSetsChoice({super.key, required this.sets, required this.chosen, required this.asksTables, required this.asksContracts, required this.onChanged});

  /// The project's column sets.
  final ColumnSets sets;

  /// The sets chosen.
  final ItemSets chosen;

  /// Whether the set of its tables is asked.
  final bool asksTables;

  /// Whether the set of its contracts is asked.
  final bool asksContracts;

  /// Called with the sets chosen instead.
  final ValueChanged<ItemSets> onChanged;

  Widget _choice(String label, String setId, ValueChanged<String> onChosen, {required bool ofContracts}) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: DropdownButtonFormField<String>(
      key: CategoriesScreen.setKey(ofContracts: ofContracts),
      initialValue: setId,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final set in sets.all)
          DropdownMenuItem(
            key: CategoriesScreen.setOptionKey(set.id, ofContracts: ofContracts),
            value: set.id,
            child: Text(set.name, key: CategoriesScreen.setOptionKey(set.id, ofContracts: ofContracts).label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) => onChosen(id ?? setId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (asksTables) _choice(words.columnSetsOfTables, chosen.setId, (id) => onChanged((setId: id, contractsSetId: chosen.contractsSetId)), ofContracts: false),
        if (asksContracts) _choice(words.columnSetsOfContracts, chosen.contractsSetId, (id) => onChanged((setId: chosen.setId, contractsSetId: id)), ofContracts: true),
      ],
    );
  }
}

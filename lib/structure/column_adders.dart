// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'columns.dart';
import 'new_list_dialog.dart';
import 'project_lists.dart';
import 'set_column.dart';
import 'set_columns_screen.dart';

/// What a tap adds to a set (redix-api #193, R51 to R53): a part of the entry, its name ready, gray once the set holds it; a value, asking its name alone; one of the project's
/// lists, gray once the set offers it, or a new one with its choices.
class ColumnAdders extends StatelessWidget {
  /// What adds to [columns], among the project's [lists], gray unless [mayChange].
  const ColumnAdders({super.key, required this.columns, required this.lists, required this.mayChange});

  /// The set's columns.
  final Columns columns;

  /// The project's lists.
  final ProjectLists lists;

  /// Whether the signed-in user may add one now.
  final bool mayChange;

  static const _parts = [ColumnHolds.description, ColumnHolds.supplier, ColumnHolds.paymentMethod, ColumnHolds.file, ColumnHolds.agreement];

  static const _values = [ColumnHolds.text, ColumnHolds.number, ColumnHolds.money, ColumnHolds.date];

  /// The chip that adds what [value] names, called [name]; gray, saying [held], once the set has it.
  Widget _chip(String value, String name, VoidCallback onPressed, {String held = ''}) {
    final key = SetColumnsScreen.addKey(value);
    return ActionChip(
      key: key,
      avatar: Icon(Icons.add, key: key.icon),
      label: Text(name, key: key.label),
      tooltip: held.isEmpty ? null : held,
      onPressed: mayChange && held.isEmpty ? onPressed : null,
    );
  }

  Widget _group(Key key, String title, List<Widget> chips, BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, key: key, style: Theme.of(context).textTheme.bodySmall),
      Wrap(spacing: 8, children: chips),
    ],
  );

  /// Adds a list and its column, then reads the lists again, which have one more.
  Future<String> _addList(String name, List<String> choices) async {
    final refusal = await columns.addList(name, choices);
    await lists.load();
    return refusal;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    void add(String name, ColumnHolds holds, {String listId = ''}) => showRefusalOf(context, columns.add(name, holds, listId: listId));
    void ask(Widget dialog) => showDialog<void>(context: context, builder: (_) => dialog);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(words.columnsNew, key: SetColumnsScreen.addersTitleKey, style: Theme.of(context).textTheme.titleSmall),
        _group(SetColumnsScreen.partsKey, words.columnsHoldsEntry, [
          for (final part in _parts)
            _chip(part.name, words.text(part.nameKey), () => add(words.text(part.nameKey), part), held: columns.holdFact(part) ? words.columnsHoldsTaken : ''),
        ], context),
        _group(SetColumnsScreen.valuesKey, words.columnsHoldsValues, [
          for (final value in _values)
            _chip(
              value.name,
              words.text(value.wordKey),
              () => ask(OneFieldDialog(title: words.columnsNew, label: words.columnsName, saveLabel: words.columnsNew, onSave: (name) => columns.add(name, value))),
            ),
        ], context),
        _group(SetColumnsScreen.listsKey, words.columnsHoldsLists, [
          for (final list in lists.all)
            _chip(list.id, list.name, () => add(list.name, ColumnHolds.list, listId: list.id), held: columns.offers(list.id) ? words.columnsHoldsTaken : ''),
          _chip(ColumnHolds.list.name, words.listsNew, () => ask(NewListDialog(onSave: _addList))),
        ], context),
      ],
    );
  }
}

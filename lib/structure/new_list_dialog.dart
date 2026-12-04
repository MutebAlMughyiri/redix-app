// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';

/// Asks for a new list with its choices, wherever one is made (redix-api #193, R53): its name and a field for each choice, one more at a tap. A choice left empty is not sent.
class NewListDialog extends StatefulWidget {
  /// The dialog whose Add list calls [onSave] with the name and the choices typed.
  const NewListDialog({super.key, required this.onSave});

  /// Sends the list, answering an empty string once saved, otherwise the word key of the refusal.
  final Future<String> Function(String name, List<String> choices) onSave;

  /// The heading over the choices.
  static const choicesKey = Key('newList.choices');

  /// The field of the choice at [at].
  static Key choiceKey(int at) => Key('newList.choice.$at');

  /// The button that adds a choice's field.
  static const anotherKey = Key('newList.another');

  @override
  State<NewListDialog> createState() => _NewListDialogState();
}

class _NewListDialogState extends State<NewListDialog> {
  final _name = TextEditingController();
  final _choices = [TextEditingController(), TextEditingController()];

  @override
  void dispose() {
    for (final field in [_name, ..._choices]) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.listsNew,
      saveLabel: words.listsNew,
      onSave: () => widget.onSave(_name.text, [for (final choice in _choices) if (choice.text.trim().isNotEmpty) choice.text]),
      children: [
        TextField(
          key: OneFieldDialog.fieldKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.listsName),
        ),
        const SizedBox(height: 16),
        Text(words.columnsChoices, key: NewListDialog.choicesKey, style: Theme.of(context).textTheme.titleSmall),
        for (final (at, choice) in _choices.indexed)
          TextField(
            key: NewListDialog.choiceKey(at),
            controller: choice,
            decoration: InputDecoration(labelText: words.listsChoiceName),
          ),
        TextButton.icon(
          key: NewListDialog.anotherKey,
          icon: Icon(Icons.add, key: NewListDialog.anotherKey.icon),
          label: Text(words.listsAnotherChoice, key: NewListDialog.anotherKey.label),
          onPressed: () => setState(() => _choices.add(TextEditingController())),
        ),
      ],
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'list_choices_screen.dart';
import 'project_list.dart';
import 'project_lists.dart';

/// Asks for a new choice of a list, or changes one (redix-api #193, R9): its name and the sign it gives its entry's amount. A sign that would give a column set two lists with
/// signs is refused over that set.
class ChoiceDialog extends StatefulWidget {
  /// The dialog adding to [list], or changing its [choice] when that is one, through [lists].
  const ChoiceDialog({super.key, required this.list, required this.choice, required this.lists});

  /// The list the choice is of.
  final ProjectList list;

  /// The choice to change; none for a new one.
  final ListChoice choice;

  /// The way to change it.
  final ProjectLists lists;

  @override
  State<ChoiceDialog> createState() => _ChoiceDialogState();
}

class _ChoiceDialogState extends State<ChoiceDialog> {
  late final _name = TextEditingController(text: widget.choice.name);
  late var _sign = widget.choice.sign;

  bool get _isNew => widget.choice == ListChoice.none;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<String> _save() => _isNew ? widget.lists.addChoice(widget.list, _name.text, _sign) : widget.lists.editChoice(widget.list, widget.choice, _name.text, _sign);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: _isNew ? words.listsNewChoice : words.entriesEdit,
      saveLabel: _isNew ? words.listsNewChoice : words.columnsSave,
      onSave: _save,
      refusedOver: () => [widget.lists.refusedSet],
      children: [
        TextField(
          key: OneFieldDialog.fieldKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.listsChoiceName),
        ),
        const SizedBox(height: 8),
        RadioGroup<ChoiceSign>(
          groupValue: _sign,
          onChanged: (sign) => setState(() => _sign = sign ?? _sign),
          child: Column(
            children: [
              for (final sign in ChoiceSign.values)
                RadioListTile<ChoiceSign>(
                  key: ListChoicesScreen.signKey(sign),
                  contentPadding: EdgeInsets.zero,
                  value: sign,
                  title: Text(words.text(sign.wordKey), key: ListChoicesScreen.signKey(sign).title),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

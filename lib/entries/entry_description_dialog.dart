// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'add_entry_screen.dart';
import 'opened_entry.dart';

/// «تعديل الوصف»: an entry's description alone, changed whatever it stands at, an approved one too (AC-50.2, redix-api findings row 525).
class EntryDescriptionDialog extends StatefulWidget {
  /// The dialog changing the description of the entry [opened] holds, starting from the description it holds, read before the screen's lists are, so a
  /// description is never cleared by a dialog opened early (findings row 699), and setting what [description] shows once kept.
  const EntryDescriptionDialog({super.key, required this.opened, required this.description});

  /// The entry whose description changes.
  final OpenedEntry opened;

  /// The description the entry's screen shows.
  final TextEditingController description;

  @override
  State<EntryDescriptionDialog> createState() => _EntryDescriptionDialogState();
}

class _EntryDescriptionDialogState extends State<EntryDescriptionDialog> {
  late final _typed = TextEditingController(text: widget.opened.value.description);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  /// Saves what was typed; once kept the screen shows it. Returns an empty string once kept, otherwise the word key of the refusal.
  Future<String> _save() async {
    final refusal = await widget.opened.describe(_typed.text);
    if (refusal.isEmpty) {
      widget.description.text = _typed.text.trim();
    }
    return refusal;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.entriesEditDescription,
      saveLabel: words.usersSave,
      onSave: _save,
      children: [
        TextField(key: AddEntryScreen.describeKey.field, controller: _typed, maxLines: 4, decoration: InputDecoration(labelText: words.expensesDescription)),
      ],
    );
  }
}

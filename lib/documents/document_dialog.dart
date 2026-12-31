// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../attachments/phone_files.dart';
import '../attachments/picked_file.dart';
import '../ui/busy.dart';
import '../ui/change_dialog.dart';
import '../ui/entry_field.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'documents.dart';
import 'documents_screen.dart';

/// The dialog adding a document to the project: its name, its group and its file (UC-064), in a file of its own (redix-api findings row 414).
class DocumentDialog extends StatefulWidget {
  /// The dialog adding to [documents], picking the file through [capture].
  const DocumentDialog({super.key, required this.documents, required this.capture});

  /// The project's documents, which the dialog adds to.
  final Documents documents;

  /// How the file is picked.
  final PhoneFiles capture;

  @override
  State<DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<DocumentDialog> {
  final _name = TextEditingController();
  var _group = '';
  var _file = PickedFile.none();
  var _fileMessage = '';

  @override
  void initState() {
    super.initState();
    widget.documents.groups.loadOnOpen();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await whileBusy(context, widget.capture.fromAnyFile());
    if (mounted) {
      setState(() {
        _fileMessage = file.failure;
        _file = file.isNone ? _file : file;
      });
    }
  }

  Future<String> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final words = Words.of(context);
    if (_file.isNone) {
      return WordKey.documentsFileRequired;
    }
    final refusal = await whileBusy(context, widget.documents.add(_file, _name.text, _group));
    if (refusal.isEmpty) {
      showMessage(messenger, words, WordKey.documentsSaved);
    }
    return refusal;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.documentsAdd,
      saveLabel: words.documentsSave,
      onSave: _save,
      children: [
        entryField(key: DocumentsScreen.nameKey, controller: _name, label: words.documentsName, onChanged: (_) {}),
        Autocomplete<String>(
          optionsBuilder: (typed) => widget.documents.groups.value.where((group) => group.contains(typed.text.trim())),
          onSelected: (group) => _group = group,
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextField(
            key: DocumentsScreen.groupKey,
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(labelText: words.documentsGroup, helperText: words.documentsGroupHint, helperMaxLines: 2),
            onChanged: (typed) => _group = typed,
          ),
        ),
        OutlinedButton(key: DocumentsScreen.fileKey, onPressed: _pickFile, child: Text(_file.isNone ? words.documentsFile : _file.name, key: DocumentsScreen.fileKey.label)),
        Text(_fileMessage.isEmpty ? words.documentsFileHint : words.text(_fileMessage), key: DocumentsScreen.fileHintKey, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

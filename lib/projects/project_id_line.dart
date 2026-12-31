// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';

/// The project's UUID on More info, which someone types to ask to join it (redix-api #202 R4), and Copy UUID beside it for everyone in the project (D5).
class ProjectIdLine extends StatelessWidget {
  /// The UUID of [project] and the button that copies it.
  const ProjectIdLine({super.key, required this.project});

  /// The project whose UUID it shows.
  final Project project;

  /// Puts the project's UUID on the clipboard and says so (R4).
  Future<void> _copyId(BuildContext context) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: project.id));
    showMessage(messenger, words, WordKey.projectInfoIdCopied);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(project.id, key: ProjectInfoScreen.projectIdKey, textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.bodySmall)),
      TextButton(
        key: ProjectInfoScreen.copyIdKey,
        onPressed: () => _copyId(context),
        child: Text(Words.of(context).projectInfoCopyId, key: ProjectInfoScreen.copyIdKey.label),
      ),
    ],
  );
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../reports/report_files.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project.dart';

/// What «تصدير ملف» puts in the file (redix-api #130): the whole project, or its settings alone (#115).
enum ProjectFilePart {
  /// Every table, its approved entries and the actual balances.
  project('projects.exportWhole', 'projects.exportWholeHint', Icons.inventory_2_outlined),

  /// The categories, items, tables, columns, payment methods and suppliers.
  settings('projects.exportSettingsOnly', 'projects.exportSettingsHint', Icons.tune);

  const ProjectFilePart(this.wordKey, this.hintKey, this.icon);

  /// The key of the word naming it.
  final String wordKey;

  /// The key of the word saying what it holds.
  final String hintKey;

  /// Its icon.
  final IconData icon;

  /// Its row in the list «تصدير ملف» opens.
  Key get key => Key('projectFile.$name');
}

/// «تصدير ملف» (redix-api #130 D9): asks what goes into the file, then hands it on through [files] as a report's file is, saved or shared, named for [project] and for
/// its settings.
Future<void> exportProjectFile(BuildContext context, Project project, ReportFiles files) async {
  final words = Words.of(context);
  final part = await showModalBottomSheet<ProjectFilePart>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final part in ProjectFilePart.values)
            ListTile(
              key: part.key,
              leading: Icon(part.icon, key: part.key.icon),
              title: Text(words.text(part.wordKey), key: part.key.title),
              subtitle: Text(words.text(part.hintKey), key: part.key.subtitle),
              onTap: () => Navigator.pop(sheet, part),
            ),
        ],
      ),
    ),
  );
  if (part == null || !context.mounted) {
    return;
  }
  final name = part == ProjectFilePart.settings ? words.projectsSettingsFileName.fill([project.name]) : project.name;
  await handReportFile(context, files, '/projects/${project.id}/project-file?part=${part.name}', name, ReportFileKind.projectFile);
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../attachments/phone_files.dart';
import '../attachments/picked_file.dart';
import '../reports/report_files.dart';
import '../reports/report_file_kind.dart';
import '../ui/busy.dart';
import '../ui/confirm_dialog.dart';
import '../ui/messages.dart';
import '../words/word_fill.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import '../projects/project.dart';
import 'project_file_refusals_screen.dart';
import '../projects/projects.dart';

/// The message saying what an import brought.
const importedKey = Key('projectFile.imported');

/// Exports the tables of [project] as a project workbook (redix-api #193 R13, #199 R6), handed over through [files] as a report's file is.
Future<void> exportProjectTables(BuildContext context, Project project, ReportFiles files) =>
    handReportFile(context, files, '/projects/${project.id}/project-file', Words.of(context).projectsTablesFileName.fill([project.name]), ReportFileKind.tables);

/// Imports a project file or workbook into [project] (UC-071, FR-57, redix-api #199): the file picked from the phone through [capture]; what it would bring, asked first; then what it brought, in a message,
/// or the rows it refused, on a screen of their own (redix-api #132, #193 R13).
Future<void> importProjectFile(BuildContext context, Project project, Projects projects, PhoneFiles capture) async {
  final words = Words.of(context);
  final file = await whileBusy(context, capture.fromProjectFiles());
  if (!context.mounted) {
    return;
  }
  if (file.failure.isNotEmpty) {
    showMessage(ScaffoldMessenger.of(context), words, file.failure);
  }
  if (file.isNone) {
    return;
  }
  final preview = await _answered(context, project, projects.previewImport(project, file));
  if (preview.refusal.isNotEmpty || !context.mounted) {
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (_) => ConfirmDialog(
      title: words.projectsImportFile,
      subject: file.name,
      explanation: [preview.brings.lineIn(project, words), words.projectsLoadFileWhat].join('\n'),
      confirmLabel: words.projectsImportFile,
      onConfirm: () => _import(context, project, projects, file),
    ),
  );
}

Future<void> _import(BuildContext context, Project project, Projects projects, PickedFile file) async {
  final words = Words.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final imported = await _answered(context, project, projects.importFile(project, file));
  if (imported.refusal.isEmpty) {
    showText(messenger, importedKey, imported.brings.lineIn(project, words));
  }
}

/// What [answering] came to; a refusal is said, its rows on a screen of their own.
Future<ProjectFileAnswer> _answered(BuildContext context, Project project, Future<ProjectFileAnswer> answering) async {
  final words = Words.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final answer = await whileBusy(context, answering);
  if (answer.refusal == WordKey.projectsLoadFileRowsRefused && context.mounted) {
    await context.push(ProjectFileRefusalsScreen.pathOf(project.id), extra: answer.refusals);
  } else if (answer.refusal.isNotEmpty) {
    showMessage(messenger, words, answer.refusal);
  }
  return answer;
}

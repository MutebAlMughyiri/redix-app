// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../attachments/invoice_capture.dart';
import '../attachments/picked_file.dart';
import '../reports/report_files.dart';
import '../ui/busy.dart';
import '../ui/confirm_dialog.dart';
import '../ui/messages.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_file_refusals_screen.dart';
import 'projects.dart';

/// The message saying what an import brought.
const importedKey = Key('projectFile.imported');

/// Exports the tables of [project] as a project workbook (redix-api #193 R13, #199 R6), handed over through [files] as a report's file is.
Future<void> exportProjectTables(BuildContext context, Project project, ReportFiles files) =>
    handReportFile(context, files, '/projects/${project.id}/project-file', Words.of(context).projectsTablesFileName.fill([project.name]), ReportFileKind.tables);

/// Imports a project file or workbook into [project] (UC-071, FR-57, redix-api #199): the file picked from the phone through [capture]; what it would bring, asked first; then what it brought, in a message,
/// or the rows it refused, on a screen of their own (redix-api #132, #193 R13).
Future<void> importProjectFile(BuildContext context, Project project, Projects projects, InvoiceCapture capture) async {
  final words = Words.of(context);
  final file = await whileBusy(context, capture.fromProjectFiles());
  if (!context.mounted) {
    return;
  }
  if (file.failure.isNotEmpty) {
    showMessage(ScaffoldMessenger.of(context), words, file.failure);
  }
  if (file.isNone || !await _answered(context, project, projects, projects.previewImport(project, file)) || !context.mounted) {
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (_) => ConfirmDialog(
      title: words.projectsImportFile,
      subject: file.name,
      explanation: [projects.lastImport.lineIn(project, words), words.projectsLoadFileWhat].join('\n'),
      confirmLabel: words.projectsImportFile,
      onConfirm: () => _import(context, project, projects, file),
    ),
  );
}

Future<void> _import(BuildContext context, Project project, Projects projects, PickedFile file) async {
  final words = Words.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (await _answered(context, project, projects, projects.importFile(project, file))) {
    showText(messenger, importedKey, projects.lastImport.lineIn(project, words));
  }
}

/// Whether [answering] refused nothing; a refusal is said, its rows on a screen of their own.
Future<bool> _answered(BuildContext context, Project project, Projects projects, Future<String> answering) async {
  final words = Words.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final refusal = await whileBusy(context, answering);
  if (refusal == 'projects.loadFile.rowsRefused' && context.mounted) {
    await context.push(ProjectFileRefusalsScreen.pathOf(project.id), extra: projects.lastRefusals);
  } else if (refusal.isNotEmpty) {
    showMessage(messenger, words, refusal);
  }
  return refusal.isEmpty;
}

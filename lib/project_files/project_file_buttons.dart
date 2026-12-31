// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../attachments/phone_files.dart';
import '../auth/permission.dart';
import '../reports/report_files.dart';
import '../ui/reasoned_button.dart';
import '../words/words.dart';
import '../projects/project.dart';
import 'project_archive.dart';
import 'project_file_loading.dart';
import '../projects/project_info_screen.dart';
import '../projects/projects.dart';

/// The project's files on More info, as the web's More info has them (the owner, 8 Dec 2026): «تصدير الجداول» and «استيراد ملف» (UC-071), «أرشفة المشروع» and
/// «استرجاع المشروع» (UC-073), each gray, saying why, without its own permission of «ملفات المشروع», import and retrieve in a finished project too (AC-57.2,
/// redix-api #193 R13, D10, #208 R1).
class ProjectFileButtons extends StatelessWidget {
  /// The buttons of [project], loading into it through [projects], picking a file through [capture] and handing one over through [files].
  const ProjectFileButtons({super.key, required this.project, required this.projects, required this.capture, required this.files});

  /// The project whose files they take and load.
  final Project project;

  /// The projects, which import a file and retrieve an archive.
  final Projects projects;

  /// The phone's files, which a project file and an archive are picked from.
  final PhoneFiles capture;

  /// How the project's tables and archive reach the phone, as a report's file does.
  final ReportFiles files;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        reasonedButton(OutlinedButton.new, ProjectInfoScreen.exportTablesKey, words.projectsExportTables, () => exportProjectTables(context, project, files), reason: project.lacking(Permission.exportProjectFile, words)),
        reasonedButton(OutlinedButton.new, ProjectInfoScreen.importFileKey, words.projectsImportFile, () => importProjectFile(context, project, projects, capture), reason: project.refusal(Permission.importProjectFile, words)),
        reasonedButton(OutlinedButton.new, ProjectInfoScreen.archiveKey, words.projectsArchive, () => archiveProject(context, project, files), reason: project.wholeLacking(Permission.archiveProject, words)),
        reasonedButton(OutlinedButton.new, ProjectInfoScreen.retrieveKey, words.projectsRetrieve, () => retrieveProject(context, project, projects, capture), reason: project.wholeRefusal(Permission.retrieveProject, words)),
      ],
    );
  }
}

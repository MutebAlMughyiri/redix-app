// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../format/parts_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project.dart';

/// What importing a project file brings (UC-071, redix-api #193 R13): how many of each part it adds, and the entries it records, in how many tables, with its report.
class ProjectFileImport {
  /// The import the API describes in [json].
  ProjectFileImport.fromJson(Map<String, dynamic> json)
    : _adds = [for (final added in json['adds'] as List<dynamic>? ?? const []) (part: (added as Map<String, dynamic>)['part'] as String, count: added['count'] as int)],
      _entries = json['entries'] as int? ?? 0,
      _tables = json['tables'] as int? ?? 0,
      _report = json['report'] as int? ?? 0;

  final List<({String part, int count})> _adds;
  final int _entries, _tables, _report;

  /// What it brings into [project], in [words]: what it adds, or that the project has everything already; then the entries it records, and the report when it issues one (say only
  /// what happened).
  String lineIn(Project project, Words words) => partsLine([
    if (_adds.isEmpty) words.projectsImportNothing else words.projectsImportAdds.fill([project.name, partsLine([for (final added in _adds) words.text('projects.importPart.${added.part}').fill(['${added.count}'])])]),
    if (_report > 0) words.projectsLoadFileDone.fill(['$_entries', '$_tables', '$_report']) else if (_entries > 0) words.projectsLoadFileDoneNoReport.fill(['$_entries', '$_tables']),
  ]);
}

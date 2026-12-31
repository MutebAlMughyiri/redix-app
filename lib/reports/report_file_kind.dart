// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/word_getters.g.dart';
import 'file_handling.dart';

/// A kind of file a report comes as, and what can be done with it.
enum ReportFileKind {
  /// The PDF.
  pdf('pdf', 'application/pdf', WordKey.reportsPdf, Icons.picture_as_pdf_outlined, [FileHandling.save, FileHandling.share]),

  /// The workbook.
  excel('xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', WordKey.reportsExcel, Icons.table_chart_outlined, [FileHandling.save, FileHandling.share]),

  /// The PDF, printed.
  print('pdf', 'application/pdf', WordKey.reportsPrint, Icons.print_outlined, [FileHandling.print]),

  /// A project's tables, as a project workbook (UC-071, redix-api #199).
  tables('xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', WordKey.projectsExportTables, Icons.table_rows_outlined, [FileHandling.save, FileHandling.share]),

  /// A project's archive (UC-073).
  archive('json', 'application/json', WordKey.projectsArchive, Icons.archive_outlined, [FileHandling.save, FileHandling.share]),

  /// Every file of the VAT statement's expenses, as one ZIP (the owner, 28 Dec 2026, redix-app #113).
  vatFiles('zip', 'application/zip', WordKey.vatFiles, Icons.folder_zip_outlined, [FileHandling.save, FileHandling.share]);

  const ReportFileKind(this.extension, this.mimeType, this.wordKey, this.icon, this.handings);

  /// The end of the file's address and of its name.
  final String extension;

  /// What the file is.
  final String mimeType;

  /// The key of the word on its button.
  final String wordKey;

  /// Its button's icon.
  final IconData icon;

  /// What its button offers; asked once when there is more than one.
  final List<FileHandling> handings;
}

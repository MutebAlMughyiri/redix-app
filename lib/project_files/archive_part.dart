// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What a retrieve's preview counts, now and after, each as the API names it (UC-073 D8).
enum ArchivePart {
  /// القيود.
  entries,

  /// العقود.
  contracts,

  /// الحسابات.
  accounts,

  /// الموردون.
  suppliers,

  /// البنود.
  items,

  /// الملفات: the attachments and documents' files.
  attachments;

  /// The word that names it.
  String get wordKey => 'projects.retrieve.part.$name';
}

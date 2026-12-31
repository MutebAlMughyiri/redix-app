// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// Where a project stands, as the API says it (FR-04), each knowing its word so no reader needs to tell them apart.
enum ProjectStatus {
  /// Entries are recorded and approved.
  active(WordKey.projectsActive),

  /// Closed: read-only, with its reports still available (AC-04.1).
  finished(WordKey.projectsFinished),

  /// Registered, and waiting for the admin; nothing can be done in it yet (BR-34).
  pendingApproval(WordKey.projectsPending),

  /// Refused by the admin, saying why; nothing can be done in it (BR-34).
  rejected(WordKey.projectsRejected);

  const ProjectStatus(this.wordKey);

  /// The key of the word that names this status.
  final String wordKey;
}

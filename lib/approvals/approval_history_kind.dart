// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/word_getters.g.dart';

/// What a line of the approval history says was decided, each knowing its word and its icon (the owner, 12 Nov 2026).
enum ApprovalHistoryKind {
  /// An entry was approved.
  approved(WordKey.historyEntryApproved, Icons.done_all),

  /// An entry was rejected, with a reason.
  rejected(WordKey.historyEntryRejected, Icons.close);

  const ApprovalHistoryKind(this.wordKey, this.icon);

  /// The key of the word that says it.
  final String wordKey;

  /// What shows beside it.
  final IconData icon;
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

/// What a line of «سجل المشروع» says was done, each knowing its word and its icon (redix-api #86, D5).
enum HistoryAction {
  /// A record was added.
  created(Icons.add_circle_outline),

  /// A record was changed.
  changed(Icons.edit_outlined),

  /// A record was deleted.
  deleted(Icons.delete_outline),

  /// A record was disabled.
  disabled(Icons.block),

  /// A record was enabled again.
  enabled(Icons.check_circle_outline),

  /// An entry was saved as a draft.
  drafted(Icons.edit_note),

  /// An entry was sent for approval.
  sent(Icons.send_outlined),

  /// An entry or a project was approved.
  approved(Icons.done_all),

  /// An entry or a project was rejected.
  rejected(Icons.close),

  /// A removed entry was brought back.
  restored(Icons.restore),

  /// A project was registered.
  registered(Icons.app_registration),

  /// A project was closed.
  closed(Icons.lock_outline),

  /// A file was attached.
  attached(Icons.attach_file),

  /// A permission or the sight of a table was given.
  given(Icons.key_outlined),

  /// A permission or the sight of a table was taken away.
  taken(Icons.key_off_outlined),

  /// A periodic report was issued.
  issued(Icons.summarize_outlined),

  /// A project's archive was taken (UC-073).
  archived(Icons.archive_outlined),

  /// A project was retrieved from an archive, the archive's moment under its line's about (UC-073).
  retrieved(Icons.unarchive_outlined);

  const HistoryAction(this.icon);

  /// What shows beside its line.
  final IconData icon;

  /// The key of the word saying it.
  String get wordKey => 'history.action.$name';
}

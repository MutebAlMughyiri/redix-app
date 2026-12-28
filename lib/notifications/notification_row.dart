// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../format/date_format.dart';

/// Something a person was told (UC-036): its words come from [kind], in their language.
class NotificationRow {
  /// A notification as the API sends it.
  NotificationRow.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = json['kind'] as String,
      projectId = json['projectId'] as String,
      projectName = json['projectName'] as String,
      entryId = json['entryId'] as String,
      entryNumber = json.count('entryNumber'),
      at = momentOf(json['at'] as String),
      isRead = json['isRead'] as bool;

  /// The notification's id.
  final String id;

  /// What happened, the end of its word key.
  final String kind;

  /// The project it is about.
  final String projectId;

  /// Its name.
  final String projectName;

  /// The entry tapping it opens.
  final String entryId;

  /// The number of that entry, which its words name (the owner, 28 Dec 2026); 0 for a notification about no entry.
  final int entryNumber;

  /// When it happened.
  final DateTime at;

  /// True once seen.
  final bool isRead;

  /// True when it opens no screen of its project: one about the project itself, not one of its entries, or a removal from it, the project
  /// the person's no more (UC-036, the owner, 28 Dec 2026).
  bool get isAboutProject => kind.startsWith('project') || kind == 'removedFromProject';
}

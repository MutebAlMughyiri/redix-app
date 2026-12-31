// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';

/// How many entries a search keeps of those the signed-in user sees, and how many they see: «عدد القيود: 12 من 48» (redix-api findings row 337).
class EntriesCounted {
  /// None counted yet.
  const EntriesCounted.none() : shown = 0, seen = 0;

  /// A count as the API answers it.
  EntriesCounted.fromJson(Map<String, dynamic> json) : shown = json['shown'] as int, seen = json['seen'] as int;

  /// The entries the search keeps.
  final int shown;

  /// The entries the user sees.
  final int seen;
}

/// The count under the Entries screen's filters, read on its own once the list is asked for, so the list never waits for it (the owner, 24 Nov 2026, redix-api findings
/// row 337).
class EntriesCount extends ApiObject<EntriesCounted> {
  /// The count of the project [projectId]'s entries, seen through [session].
  EntriesCount(Session session, this.projectId) : super(session, '', 'entries', _countedOf, const EntriesCounted.none());

  /// The project counted.
  final String projectId;

  /// Counts what [query] keeps, the search the list reads.
  Future<void> countFor(Map<String, Object> query) {
    pointAt(Uri(path: '/projects/$projectId/entries/count', queryParameters: query).toString());
    return load();
  }

  static EntriesCounted _countedOf(Object? json) => EntriesCounted.fromJson(json! as Map<String, dynamic>);
}

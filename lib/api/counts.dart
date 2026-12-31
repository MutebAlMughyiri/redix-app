// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'api_object.dart';
import '../auth/session.dart';

/// What the API counts of a list read a page at a time, each count by its name: the rows each filter keeps, the notifications not seen yet (redix-api #235 D7). The
/// phone holds only the pages it read, so it never counts them itself.
class Counts extends ApiObject<Map<String, int>> {
  /// The counts the API [path] answers, seen through [session], their word keys under [wordPrefix].
  Counts(Session session, String path, String wordPrefix) : super(session, path, wordPrefix, _countsOf, const {});

  /// The count named [name]; zero until the API answers it.
  int of(String name) => value[name] ?? 0;

  static Map<String, int> _countsOf(Object? json) => (json! as Map<String, dynamic>).cast<String, int>();
}

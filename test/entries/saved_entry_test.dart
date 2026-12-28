// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/saved_entry.dart';

/// The owner, 28 Dec 2026: an entry read to be changed keeps its last change, which the change sends back.
void main() {
  Map<String, dynamic> answer([Map<String, dynamic> more = const {}]) => {
    'entry': {'status': 'draft', 'amount': 150, 'movement': 'none', 'entryDate': '2026-12-28', 'description': '', 'columnValues': '{}'},
    'tableId': 'table-1',
    'isOutsideContract': false,
    'attachments': <dynamic>[],
    ...more,
  };

  test('an entry read keeps the last change the API answers with it', () {
    expect(SavedEntry.fromJson(answer({'lastChange': 41})).lastChange, 41);
  });

  test('an entry read from an API older than the last change still opens, with none', () {
    final saved = SavedEntry.fromJson(answer());

    expect(saved.isNone, isFalse);
    expect(saved.lastChange, 0);
  });
}

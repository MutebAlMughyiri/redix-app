// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/offline/connection.dart';

void main() {
  group('redix-app #93 R10, the owner 29 Dec 2026: a failure asks to check the network only while the API gave no answer at all', () {
    test('a request that got no answer says the caller\'s own word, which asks to check the network', () {
      final connection = Connection()..cut();
      expect(connection.whyFailed('history.loadFailed'), 'history.loadFailed');
    });

    test('once the API answered, a failure says its answer could not be read, never the network', () {
      final connection = Connection()
        ..cut()
        ..answered();
      expect(connection.whyFailed('history.loadFailed'), Connection.answerNotReadKey);
    });
  });
}

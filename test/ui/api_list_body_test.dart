// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/notifications/notifications.dart';
import 'package:redix/ui/api_list_body.dart';

import '../app_harness.dart';

/// redix-api #232 R12: a long list builds only the rows it shows.
void main() {
  /// An [ApiListBody] over [count] notifications, each row it builds named in [built] as it builds it; the API answering them.
  Future<FakeApi> pumpList(WidgetTester tester, int count, List<String> built) async {
    final api = FakeApi();
    for (var row = 0; row < count; row++) {
      api.addNotification();
    }
    final session = await pumpRedix(tester, api, stored: {'session': keptSession});
    final notifications = Notifications(session);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ApiListBody(
            list: notifications,
            emptyText: '',
            itemBuilder: (notification) {
              built.add(notification.id);
              return ListTile(key: ValueKey(notification.id), title: Text(notification.id));
            },
          ),
        ),
      ),
    );
    await act(tester, api, notifications.load);
    return api;
  }

  testWidgets('redix-api #232 R12: a list of 300 builds only the rows in view, not all 300', (tester) async {
    final built = <String>[];
    await pumpList(tester, 300, built);

    expect(built, isNotEmpty);
    expect(built.length, lessThan(50));
  });

  testWidgets('redix-api #232 R12, #235 R5: scrolling down builds the rows that come into view, down to the last, a page at a time', (tester) async {
    final api = await pumpList(tester, 300, []);

    for (var page = 0; page < 300 && find.byKey(const ValueKey('notification-0')).evaluate().isEmpty; page++) {
      await scrollToEnd(tester, api);
    }

    expect(find.byKey(const ValueKey('notification-0')), findsOneWidget);
  });
}

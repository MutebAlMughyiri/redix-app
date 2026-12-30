// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// redix-api #235 R8 to R11: Settings › Number of rows, the person's own number of rows each list reads at a time, 10 until they type another, 50 at most.
void main() {
  Future<FakeApi> openNumberOfRows(WidgetTester tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await scrollAndTap(tester, api, SharedSettingsScreen.numberOfRowsKey);
    return api;
  }

  Future<void> save(WidgetTester tester, FakeApi api, String typed) => act(tester, api, () async {
    await tester.enterText(find.byKey(SharedSettingsScreen.numberOfRowsFieldKey), typed);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  String typed(WidgetTester tester) => tester.widget<TextField>(find.byKey(SharedSettingsScreen.numberOfRowsFieldKey)).controller!.text;

  testWidgets('R8, R11: Settings names it Number of rows and shows 10, the number a new user starts with, which the dialog starts from', (tester) async {
    await openNumberOfRows(tester);

    expect(text(tester, SharedSettingsScreen.numberOfRowsKey.title), 'en sharedSettings.numberOfRows');
    expect(text(tester, SharedSettingsScreen.numberOfRowsKey.subtitle), '10');
    expect(typed(tester), '10');
  });

  testWidgets('R9: a number typed in Arabic digits is sent in Western digits, kept on the server, and Settings shows it', (tester) async {
    final api = await openNumberOfRows(tester);

    await save(tester, api, '٢٥');

    expect(api.sentNumbersOfRows, [25]);
    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
    expect(text(tester, SharedSettingsScreen.numberOfRowsKey.subtitle), '25');
  });

  testWidgets('R10: a number above 50 is sent as typed and kept as 50, which Settings then shows', (tester) async {
    final api = await openNumberOfRows(tester);

    await save(tester, api, '80');

    expect(api.sentNumbersOfRows, [80]);
    expect(text(tester, SharedSettingsScreen.numberOfRowsKey.subtitle), '50');
  });

  for (final refused in ['0', '-3', 'ab', '']) {
    testWidgets('R10, redix-api #107 R2: "$refused", no whole number above zero, is refused in the dialog with the API\'s word, and nothing is sent', (tester) async {
      final api = await openNumberOfRows(tester);

      await save(tester, api, refused);

      expect(text(tester, ChangeDialog.messageKey), 'en users.invalidNumberOfRows');
      expect(api.sentNumbersOfRows, isEmpty);
      expect(typed(tester), refused);
    });
  }

  testWidgets('R10: a number the API refuses stays in the dialog with its word', (tester) async {
    final api = await openNumberOfRows(tester);
    api.numberOfRowsAnswer = (status: 400, code: 'invalidNumberOfRows');

    await save(tester, api, '12');

    expect(text(tester, ChangeDialog.messageKey), 'en users.invalidNumberOfRows');
    expect(typed(tester), '12');
    expect(text(tester, SharedSettingsScreen.numberOfRowsKey.subtitle), '10');
  });

  testWidgets('without a network the dialog says so, and the number typed is not lost', (tester) async {
    final api = await openNumberOfRows(tester);
    api.online = false;

    await save(tester, api, '12');

    expect(text(tester, ChangeDialog.messageKey), 'en users.noConnection');
    expect(typed(tester), '12');
  });
}

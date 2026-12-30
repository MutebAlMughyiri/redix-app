// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/app_version.dart';

import '../app_harness.dart';

/// The word before the version, then the version's three numbers: never the build number (redix-app #124 R3, R4). A test build passes no
/// commit, so nothing follows them.
final versionLine = matches(RegExp(r'^en app\.version \d+\.\d+\.\d+$'));

void main() {
  testWidgets('R1: the sign-in screen shows the installed version at its foot', (tester) async {
    await pumpRedix(tester, FakeApi());

    expect(tester.widget<Text>(find.byKey(AppVersion.lineKey)).data, versionLine);
  });

  testWidgets('R2: Shared settings shows the installed version at the foot of its list, below its last row', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    await bringIntoView(tester, find.byKey(AppVersion.lineKey));

    expect(tester.widget<Text>(find.byKey(AppVersion.lineKey)).data, versionLine);
    expect(tester.getTopLeft(find.byKey(AppVersion.lineKey)).dy, greaterThan(tester.getTopLeft(find.byKey(SharedSettingsScreen.licensesKey)).dy));
  });

  test('R5: the line carries the commit the build was made from, kept whole inside Arabic', () {
    expect(AppVersion.lineOf('الإصدار', '1.0.0', 'abc1234'), 'الإصدار 1.0.0 \u2068(abc1234)\u2069');
    expect(AppVersion.lineOf('الإصدار', '1.0.0', ''), 'الإصدار 1.0.0');
  });
}

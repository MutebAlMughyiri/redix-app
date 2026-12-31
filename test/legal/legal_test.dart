// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/api/api.dart';
import 'package:redix/legal/legal_page.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../app_harness.dart';

void main() {
  late FakeBrowser browser;

  setUp(() => UrlLauncherPlatform.instance = browser = FakeBrowser());

  Future<FakeApi> openSettingsSignedIn(WidgetTester tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    return api;
  }

  testWidgets('R7: Settings opens the privacy policy and the terms in the phone\'s browser, from the API that serves them', (tester) async {
    final api = await openSettingsSignedIn(tester);

    expect(find.byKey(LegalPage.privacy.key.title), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(LegalPage.privacy.key.title)).data, 'en legal.privacy');
    await scrollAndTap(tester, api, LegalPage.privacy.key);
    await scrollAndTap(tester, api, LegalPage.terms.key);

    expect(browser.opened, ['$apiBaseUrl/privacy externalApplication', '$apiBaseUrl/terms externalApplication']);
  });

  testWidgets('R8: Settings opens Flutter\'s own page of the licences of the packages the app ships', (tester) async {
    final api = await openSettingsSignedIn(tester);

    await scrollAndTap(tester, api, SharedSettingsScreen.licensesKey);
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

/// redix-api #190 R2, D12: Settings › «اسمي وجوالي», where one types the name others see and the mobile that signs in too.
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<FakeApi> openDetails(WidgetTester tester) async {
    final api = FakeApi()..mobile = '0500000000';
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
    expect(text(tester, SharedSettingsScreen.myDetailsKey.title), 'en settings.myDetails');
    expect(text(tester, SharedSettingsScreen.myDetailsKey.subtitle), 'A Z · 0500000000');
    await scrollAndTap(tester, api, SharedSettingsScreen.myDetailsKey);
    return api;
  }

  Future<void> save(WidgetTester tester, FakeApi api, {String name = 'A Z', String mobile = '0500000000'}) => act(tester, api, () async {
    await tester.enterText(find.byKey(SharedSettingsScreen.myNameKey), name);
    await tester.enterText(find.byKey(SharedSettingsScreen.myMobileKey), mobile);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  testWidgets('the dialog starts from the name and mobile the session says', (tester) async {
    await openDetails(tester);

    expect(tester.widget<TextField>(find.byKey(SharedSettingsScreen.myNameKey)).controller!.text, 'A Z');
    expect(tester.widget<TextField>(find.byKey(SharedSettingsScreen.myMobileKey)).controller!.text, '0500000000');
  });

  testWidgets('a changed name and a mobile in Arabic digits are kept, the mobile sent in Western digits, and Settings shows them', (tester) async {
    final api = await openDetails(tester);

    await save(tester, api, name: 'سارة', mobile: '٠٥٠٠٠٠٠٠٠١');

    expect(api.sentDetails, [
      {'displayName': 'سارة', 'mobile': '0500000001'},
    ]);
    expect(find.byKey(ChangeDialog.saveKey), findsNothing);
    expect(text(tester, SharedSettingsScreen.whoKey.title), 'سارة');
    expect(text(tester, SharedSettingsScreen.myDetailsKey.subtitle), 'سارة · 0500000001');
  });

  testWidgets('D12: a name left empty becomes the email, which then shows once', (tester) async {
    final api = await openDetails(tester);

    await save(tester, api, name: '', mobile: '');

    expect(text(tester, SharedSettingsScreen.whoKey.title), 'owner@example.com');
    expect(text(tester, SharedSettingsScreen.whoKey.subtitle), '');
  });

  testWidgets("redix-api #107 R2: a mobile that is no number is refused in the dialog with the API's word, and nothing is sent", (tester) async {
    final api = await openDetails(tester);

    await save(tester, api, mobile: '05-00');

    expect(text(tester, ChangeDialog.messageKey), 'en users.invalidMobile');
    expect(api.sentDetails, isEmpty);
  });

  testWidgets('D3: a mobile another account holds stays in the dialog saying so', (tester) async {
    final api = await openDetails(tester);
    api.detailsAnswer = (status: 409, code: 'mobileTaken');

    await save(tester, api, mobile: '0500000001');

    expect(text(tester, ChangeDialog.messageKey), 'en users.mobileTaken');
    expect(tester.widget<TextField>(find.byKey(SharedSettingsScreen.myMobileKey)).controller!.text, '0500000001');
  });

  testWidgets('without a network the dialog says so, and nothing typed is lost', (tester) async {
    final api = await openDetails(tester);
    api.online = false;

    await save(tester, api, name: 'سارة');

    expect(text(tester, ChangeDialog.messageKey), 'en users.noConnection');
    expect(tester.widget<TextField>(find.byKey(SharedSettingsScreen.myNameKey)).controller!.text, 'سارة');
  });
}

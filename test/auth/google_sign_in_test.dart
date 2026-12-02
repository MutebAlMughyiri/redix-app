// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:redix/auth/google_signed_in_screen.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../app_harness.dart';

void main() {
  late FakeBrowser browser;
  setUp(() => UrlLauncherPlatform.instance = browser = FakeBrowser());

  /// The instance offers signing in with Google, as its GET /config says.
  void offerGoogle() {
    config.apply({'googleSignIn': '1'});
    addTearDown(() => config.apply({}));
  }

  /// Opens [link], the app's own link REDIX's page after Google sends the phone to, as the phone hands it to the app.
  Future<void> open(WidgetTester tester, FakeApi api, String link) =>
      act(tester, api, () async => GoRouter.of(tester.element(find.byKey(SignInScreen.loginKey))).go(link));

  testWidgets('redix-api #190 R20, #188 R7: the Google button stands under the one that sends a code, under «أو», and only where the instance offers Google', (tester) async {
    await pumpRedix(tester, FakeApi());
    expect(find.byKey(SignInScreen.googleKey), findsNothing);
    expect(find.byKey(SignInScreen.orKey), findsNothing);

    offerGoogle();
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(SignInScreen.orKey)).data, 'en signIn.or', reason: 'the button comes as the config is read, after the screen first shows');
    expect(tester.widget<Text>(find.byKey(SignInScreen.googleKey.label)).data, 'en signIn.google');
    expect(tester.getTopLeft(find.byKey(SignInScreen.googleKey)).dy, greaterThan(tester.getTopLeft(find.byKey(SignInScreen.sendCodeKey)).dy));
  });

  testWidgets("redix-api #188 R1, R3, R8: the button opens Google in the phone's browser, sending this build's id, its language and the S256 challenge of a "
      'verifier the phone keeps', (tester) async {
    offerGoogle();
    final api = FakeApi();
    await pumpRedix(tester, api, locale: const Locale('ar'));

    await act(tester, api, () => tester.tap(find.byKey(SignInScreen.googleKey)));

    expect(browser.opened, hasLength(1));
    final opened = Uri.parse(browser.opened.single.split(' ').first);
    final verifier = await const FlutterSecureStorage().read(key: 'googleVerifier') ?? '';
    expect(browser.opened.single, endsWith(' externalApplication'));
    expect(opened.path, '/auth/google/start');
    expect(opened.queryParameters['app'], 'com.techdetails.redix');
    expect(opened.queryParameters['language'], 'ar');
    expect(verifier, hasLength(43));
    expect(opened.queryParameters['challenge'], base64Url.encode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', ''));
    expect(opened.query, isNot(contains(verifier)), reason: 'the verifier never leaves the phone before the code comes back');
  });

  testWidgets('redix-api #188 R8: the link that brings the code trades it with the kept verifier, once, and opens the app as any sign-in does', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, stored: {'googleVerifier': 'the-verifier-the-phone-kept'});

    await open(tester, api, '${GoogleSignedInScreen.path}?code=the-code-the-page-brought');

    expect(api.googleFinishes, [
      {'code': 'the-code-the-page-brought', 'verifier': 'the-verifier-the-phone-kept', 'install': (await SharedPreferences.getInstance()).getString('install_id')},
    ]);
    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'googleVerifier'), isNull, reason: 'a verifier serves one sign-in');
  });

  testWidgets('redix-api #188 R4, R8: a sign-in that did not finish, or whose code the API refuses, comes back to sign-in and says so there', (tester) async {
    final cases = {
      GoogleSignedInScreen.path: (finish: (status: 200, code: ''), said: 'en signIn.googleFailed'),
      '${GoogleSignedInScreen.path}?code=the-code-the-page-brought': (finish: (status: 401, code: 'googleFailed'), said: 'en signIn.googleFailed'),
    };
    for (final MapEntry(key: link, value: expected) in cases.entries) {
      final api = FakeApi()..googleFinishAnswer = expected.finish;
      await pumpRedix(tester, api, stored: {'googleVerifier': 'the-verifier-the-phone-kept'});

      await open(tester, api, link);

      expect(tester.widget<Text>(find.byKey(SignInScreen.messageKey)).data, expected.said, reason: link);
      expect(find.byKey(ProjectsScreen.titleKey), findsNothing, reason: link);
    }
  });

  testWidgets('redix-api #188 R8: a link that comes with no verifier kept, as one this phone did not begin, opens nothing and sends nothing', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    await open(tester, api, '${GoogleSignedInScreen.path}?code=the-code-the-page-brought');

    expect(api.googleFinishes, isEmpty);
    expect(tester.widget<Text>(find.byKey(SignInScreen.messageKey)).data, 'en signIn.googleFailed');
  });

  testWidgets('redix-api #188 R8: without a network the link says there is no connection', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, stored: {'googleVerifier': 'the-verifier-the-phone-kept'});

    api.online = false;
    await open(tester, api, '${GoogleSignedInScreen.path}?code=the-code-the-page-brought');

    expect(tester.widget<Text>(find.byKey(SignInScreen.messageKey)).data, 'en signIn.noConnection');
  });
}

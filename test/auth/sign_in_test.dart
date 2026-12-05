// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:redix/api.dart';
import 'package:redix/auth/email_code_screen.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/legal/legal_page.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/words/language_switch.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../app_harness.dart';

void main() {
  String message(WidgetTester tester) => tester.widget<Text>(find.byKey(SignInScreen.messageKey)).data!;

  String codeMessage(WidgetTester tester) => tester.widget<Text>(find.byKey(EmailCodeScreen.messageKey)).data!;

  testWidgets('without a session the app opens on sign-in', (tester) async {
    await pumpRedix(tester, FakeApi());

    expect(find.byKey(SignInScreen.loginKey), findsOneWidget);
    expect(find.byKey(ProjectsScreen.titleKey), findsNothing);
  });

  testWidgets('the sign-in screen is headed with the logo, drawn from its picture, then the app name', (tester) async {
    await pumpRedix(tester, FakeApi());
    final logo = find.byKey(SignInScreen.logoKey);

    await tester.runAsync(() => precacheImage(tester.widget<Image>(logo).image, tester.element(logo)));
    await tester.pump();

    expect(tester.widget<RawImage>(find.descendant(of: logo, matching: find.byType(RawImage))).image, isNotNull);
    expect(tester.widget<Text>(find.byKey(SignInScreen.titleKey)).data, 'en app.title');
    expect(tester.getBottomLeft(logo).dy, lessThan(tester.getTopLeft(find.byKey(SignInScreen.titleKey)).dy));
  });

  testWidgets('redix-api findings row 441: under Send code one line says signing in agrees to the terms of use and the privacy policy, each a link that opens its page', (tester) async {
    final browser = FakeBrowser();
    UrlLauncherPlatform.instance = browser;
    final api = FakeApi();
    await pumpRedix(tester, api);

    final line = tester.widget<Text>(find.byKey(SignInScreen.agreementKey));
    expect(line.textSpan!.toPlainText(), startsWith('en signIn.agreement '));
    expect(tester.getTopLeft(find.byKey(SignInScreen.agreementKey)).dy, greaterThan(tester.getBottomLeft(find.byKey(SignInScreen.sendCodeKey)).dy));
    expect(tester.widget<Text>(find.byKey(LegalPage.terms.key.label)).data, 'en legal.terms');
    expect(tester.widget<Text>(find.byKey(LegalPage.privacy.key.label)).data, 'en legal.privacy');
    await scrollAndTap(tester, api, LegalPage.terms.key);
    await scrollAndTap(tester, api, LegalPage.privacy.key);

    expect(browser.opened, ['$apiBaseUrl/terms externalApplication', '$apiBaseUrl/privacy externalApplication']);
  });

  testWidgets('redix-api findings row 441: once signed in, the agreement line is gone', (tester) async {
    await pumpRedix(tester, FakeApi(), stored: {'session': keptSession});

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(find.byKey(SignInScreen.agreementKey), findsNothing);
  });

  testWidgets('UC-004: the language is chosen before signing in, and kept for after', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, locale: const Locale('ar'));
    expect(tester.widget<Text>(find.byKey(SignInScreen.titleKey)).data, 'ar app.title');

    await act(tester, api, () => tester.tap(find.byKey(LanguageSwitch.englishKey)));
    expect(tester.widget<Text>(find.byKey(SignInScreen.titleKey)).data, 'en app.title');
    expect(Directionality.of(tester.element(find.byKey(SignInScreen.titleKey))), TextDirection.ltr);

    await signIn(tester, api);
    expect(tester.widget<Text>(find.byKey(ProjectsScreen.titleKey)).data, 'en projects.choose');
  });

  testWidgets('without a network the sign-in screen keeps its language and says switching needs one', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, locale: const Locale('ar'));

    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(LanguageSwitch.englishKey)));

    expect(tester.widget<Text>(find.byKey(LanguageSwitch.messageKey)).data, 'ar myAccount.languageNeedsNetwork');
    expect(tester.widget<Text>(find.byKey(SignInScreen.titleKey)).data, 'ar app.title');
  });

  testWidgets('redix-api #190 R1, R16: one field takes an email or a mobile; what is neither is refused here with the API\'s word, and nothing is sent', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);
    expect(tester.widget<TextField>(find.byKey(SignInScreen.loginKey)).decoration!.labelText, 'en signIn.emailOrMobile');

    for (final login in ['', 'owner', '05-00']) {
      await askForCode(tester, api, login: login);
      expect(message(tester), 'en signIn.invalidLogin', reason: login);
    }

    expect(api.sentCodeRequests, isEmpty);
    expect(find.byKey(EmailCodeScreen.codeKey), findsNothing);
  });

  testWidgets("redix-api #190 R1, R14, D14: Send code asks for a code in the phone's language with this install, and opens the screen that says where it went", (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api, locale: const Locale('ar'));

    await askForCode(tester, api, login: ' b@example.com ');

    final (path, body, language) = api.sentCodeRequests.single;
    expect([path, language], ['/auth/email-code', 'ar']);
    expect(body, {'login': 'b@example.com', 'install': (await SharedPreferences.getInstance()).getString('install_id')});
    expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'ar signIn.codeTitle');
    expect(tester.widget<Text>(find.byKey(EmailCodeScreen.sentKey)).data, 'ar signIn.codeSent b@example.com');
  });

  testWidgets('redix-api #190 R16: a mobile typed in Arabic digits is sent in Western digits, and the next screen names no email', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    await askForCode(tester, api, login: '٠٥٠٠٠٠٠٠٠٠');

    expect(api.sentCodeRequests.single.$2['login'], '0500000000');
    expect(tester.widget<Text>(find.byKey(EmailCodeScreen.sentKey)).data, 'en signIn.codeSentForMobile');
  });

  testWidgets('redix-api #190 B1, B3, B4, B5, B7: a code that is not sent says why on the sign-in screen, and no code screen opens', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);
    for (final code in ['tooManyCodes', 'codesPaused', 'deviceBlocked']) {
      api.codeAnswers['/auth/email-code'] = (status: 429, code: code);
      await askForCode(tester, api);
      expect(message(tester), 'en signIn.$code');
      expectErrorAbove(tester, SignInScreen.messageKey, SignInScreen.loginKey);
    }
    expect(find.byKey(EmailCodeScreen.codeKey), findsNothing);
  });

  testWidgets('FR-01, NFR-09: the right code opens home and keeps the session in secure storage', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    await signIn(tester, api);

    expect(api.signIns, [
      {'login': 'b@example.com', 'install': (await SharedPreferences.getInstance()).getString('install_id'), 'code': '4829'},
    ]);
    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'session'), contains('new-access'));
    expect(await const FlutterSecureStorage().read(key: 'session'), contains('new-refresh'));
  });

  testWidgets('redix-api #190 R6, R18: a wrong code says so above the code, which stays to be typed again', (tester) async {
    final api = FakeApi()..signInAnswer = (status: 400, code: 'codeWrong');
    await pumpRedix(tester, api);

    await signIn(tester, api);

    expect(codeMessage(tester), 'en signIn.codeWrong');
    expectErrorAbove(tester, EmailCodeScreen.messageKey, EmailCodeScreen.codeKey);
    expect(find.byKey(ProjectsScreen.titleKey), findsNothing);
  });

  testWidgets("redix-api #107 R2, #190 R18: a code that is not the API's codeDigits digits is refused here, spending none of its tries; Arabic digits are sent in Western digits", (tester) async {
    config.apply({'codeDigits': '4'});
    addTearDown(() => config.apply({}));
    final api = FakeApi();
    await pumpRedix(tester, api);
    await askForCode(tester, api);

    await enterCode(tester, api, code: '48291');
    expect(codeMessage(tester), 'en signIn.codeWrong');
    expect(api.signIns, isEmpty);

    await enterCode(tester, api, code: ' ٤٨٢٩ ');
    expect(api.signIns.single['code'], '4829');
  });

  testWidgets('redix-api #190 R14: the code field opens the number keyboard, offers the code the phone read, and is ready to type in', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    await askForCode(tester, api);

    final code = tester.widget<TextField>(find.byKey(EmailCodeScreen.codeKey));
    expect((code.keyboardType, code.autofocus, code.decoration!.labelText), (TextInputType.number, true, 'en auth.code'));
    expect(code.autofillHints, [AutofillHints.oneTimeCode]);
  });

  testWidgets('redix-api #190 R14: the arrow goes back to the email as it was typed', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);
    await askForCode(tester, api);

    await act(tester, api, tester.pageBack);

    expect(find.byKey(EmailCodeScreen.codeKey), findsNothing);
    expect(tester.widget<TextField>(find.byKey(SignInScreen.loginKey)).controller!.text, 'b@example.com');
  });

  group('redix-api findings row 445: the phone keeps the email or mobile it asked a code for, and when', () {
    setUp(() => config.apply({'codeLifetimeMinutes': '15'}));
    tearDown(() => config.apply({}));

    Map<String, Object> askedAgo(Duration ago) => {'codeLogin': 'b@example.com', 'codeAskedAt_ms': DateTime.now().subtract(ago).millisecondsSinceEpoch};

    testWidgets("reopened within the code's minutes, the app opens at the code screen, the email under it as typed", (tester) async {
      final api = FakeApi();
      await pumpRedix(tester, api, preferences: askedAgo(const Duration(minutes: 14)));

      expect(tester.widget<Text>(find.byKey(EmailCodeScreen.sentKey)).data, 'en signIn.codeSent b@example.com');
      await act(tester, api, tester.pageBack);
      expect(tester.widget<TextField>(find.byKey(SignInScreen.loginKey)).controller!.text, 'b@example.com');
      expect(api.sentCodeRequests, isEmpty);
    });

    testWidgets("reopened after the code's minutes, the app opens at sign-in, empty", (tester) async {
      await pumpRedix(tester, FakeApi(), preferences: askedAgo(const Duration(minutes: 16)));

      expect(find.byKey(EmailCodeScreen.codeKey), findsNothing);
      expect(tester.widget<TextField>(find.byKey(SignInScreen.loginKey)).controller!.text, '');
    });

    testWidgets('asking keeps the email and the time, and the right code forgets them', (tester) async {
      final api = FakeApi();
      await pumpRedix(tester, api);
      await askForCode(tester, api);
      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getString('codeLogin'), 'b@example.com');
      expect(DateTime.now().millisecondsSinceEpoch - preferences.getInt('codeAskedAt_ms')!, inInclusiveRange(0, 60000));
      await enterCode(tester, api);
      expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
      expect([preferences.getString('codeLogin'), preferences.getInt('codeAskedAt_ms')], ['', 0]);
    });

    testWidgets('a wrong code keeps them, so the screen still reopens', (tester) async {
      final api = FakeApi()..signInAnswer = (status: 400, code: 'codeWrong');
      await pumpRedix(tester, api);
      await askForCode(tester, api);
      await enterCode(tester, api);

      expect((await SharedPreferences.getInstance()).getString('codeLogin'), 'b@example.com');
    });
  });

  testWidgets('redix-api #190 B1: another code waits a minute, its button counting down; then it asks again and counts again', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);
    await askForCode(tester, api);
    TextButton another() => tester.widget<TextButton>(find.byKey(EmailCodeScreen.anotherKey));
    String anotherLabel() => tester.widget<Text>(find.byKey(EmailCodeScreen.anotherKey.label)).data!;

    await tester.pump(const Duration(seconds: 15));
    expect(anotherLabel(), 'en signIn.anotherCodeIn 0:45');
    expect(another().onPressed, isNull);

    await tester.pump(const Duration(seconds: 45));
    expect(anotherLabel(), 'en signIn.anotherCode');
    await act(tester, api, () => tester.tap(find.byKey(EmailCodeScreen.anotherKey)));

    expect(api.sentCodeRequests, hasLength(2));
    expect(another().onPressed, isNull);
    expect(anotherLabel(), startsWith('en signIn.anotherCodeIn 0:'));
  });

  testWidgets('redix-api #190 B2: another code that is not sent says why, and the button stays to be tapped again', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);
    await askForCode(tester, api);
    await tester.pump(const Duration(seconds: 60));

    api.codeAnswers['/auth/email-code'] = (status: 429, code: 'tooManyCodes');
    await act(tester, api, () => tester.tap(find.byKey(EmailCodeScreen.anotherKey)));

    expect(codeMessage(tester), 'en signIn.tooManyCodes');
    expect(tester.widget<TextButton>(find.byKey(EmailCodeScreen.anotherKey)).onPressed, isNotNull);
  });

  testWidgets('redix-api #190 R1: the code screen opened with no email to sign in as leads to sign-in', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    await act(tester, api, () async => GoRouter.of(tester.element(find.byKey(SignInScreen.loginKey))).go(EmailCodeScreen.path));

    expect(find.byKey(SignInScreen.loginKey), findsOneWidget);
    expect(find.byKey(EmailCodeScreen.codeKey), findsNothing);
  });

  testWidgets('a server answer that names no refusal says the server could not sign in, never that there is no connection', (tester) async {
    final api = FakeApi()..signInAnswer = (status: 500, code: '');
    await pumpRedix(tester, api);

    await signIn(tester, api);

    expect(codeMessage(tester), 'en signIn.refused');
    expect(find.byKey(ProjectsScreen.titleKey), findsNothing);
  });

  testWidgets('without a network sign-in says there is no connection', (tester) async {
    final api = FakeApi();
    await pumpRedix(tester, api);

    api.online = false;
    await askForCode(tester, api);
    expect(message(tester), 'en signIn.noConnection');

    api.online = true;
    await askForCode(tester, api);
    api.online = false;
    await enterCode(tester, api);
    expect(codeMessage(tester), 'en signIn.noConnection');
  });

  testWidgets('a kept session opens home directly', (tester) async {
    await pumpRedix(tester, FakeApi(), stored: {'session': keptSession});

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
  });

  testWidgets('without a network a kept session stays open, so work goes on offline', (tester) async {
    await pumpRedix(tester, FakeApi()..online = false, stored: {'session': keptSession}, preferences: keptWords('en'));

    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
    expect(await const FlutterSecureStorage().read(key: 'session'), keptSession);
  });

  testWidgets('AC-01.3, NFR-09: a kept session the API refuses ends on sign-in, saying the session ended', (tester) async {
    await pumpRedix(tester, FakeApi()..refreshStatus = 401, stored: {'session': keptSession});

    expect(find.byKey(SignInScreen.loginKey), findsOneWidget);
    expect(message(tester), 'en signIn.sessionExpired');
    expect(await const FlutterSecureStorage().read(key: 'session'), isNull);
  });
}

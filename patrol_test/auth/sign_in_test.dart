// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/sign_in_code_screen.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/legal/legal_page.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/words/no_words_screen.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('Sign in (UC-002)', () {
    phoneCase('without a session the app opens on sign-in, headed by the logo', ($) async {
      await $.startApp();
      await $.reach($(SignInScreen.loginKey));
      final logo = find.byKey(SignInScreen.logoKey);
      await precacheImage($.tester.widget<Image>(logo).image, $.tester.element(logo));
      await $.pumpAndSettle();
      expect($.tester.widget<RawImage>(find.descendant(of: logo, matching: find.byType(RawImage))).image, isNotNull);
      await $.picture('sign-in');
    });

    phoneCase('redix-api findings row 441: under Send code one line says signing in agrees to the terms of use and the privacy policy, each a link', ($) async {
      await $.startApp();
      await $.reach($(SignInScreen.agreementKey));
      await $.says(LegalPage.terms.key.label, $.words.legalTerms);
      await $.says(LegalPage.privacy.key.label, $.words.legalPrivacy);
      expect($.tester.getTopLeft(find.byKey(SignInScreen.agreementKey)).dy, greaterThan($.tester.getBottomLeft(find.byKey(SignInScreen.sendCodeKey)).dy));
    });

    phoneCase('redix-api #190 R1: the code mailed to the email opens the app', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
    });

    phoneCase('the keyboard\'s done key asks for the code, says why a wrong one is refused, and signs in with the right one', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.fillAndPressDone(SignInScreen.loginKey, manager.email);
      await $.reach($(SignInCodeScreen.codeKey));
      final code = await Pc.codeFor(manager.email);
      await $.fillAndPressDone(SignInCodeScreen.codeKey, code == '000000' ? '000001' : '000000');
      await $.says(SignInCodeScreen.messageKey, $.words.signInCodeWrong);
      await $.fillAndPressDone(SignInCodeScreen.codeKey, code);
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('redix-api findings row 445: the app closed while the mail is read reopens at the code screen, and the code still signs in', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.askForCode(manager.email);
      await $.restartApp();
      await $.saysContaining(SignInCodeScreen.sentKey, manager.email);
      await $.enterCode(await Pc.codeFor(manager.email));
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('redix-api findings row 507: after a first start with no network, the code asked for once it is back counts down and still signs in', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.forgetTheSettings();
      await Pc.cutNetwork();
      await $.restartApp();
      await $.reach($(NoWordsScreen.retryKey));
      await Pc.restoreNetwork();
      await $(NoWordsScreen.retryKey).tap();
      await $.askForCode(manager.email);
      await $.reach($(SignInCodeScreen.timerKey));
      expect($(SignInCodeScreen.timerKey).text, isNot($.words.signInCodeExpired));
      expect($.isEnabled(SignInCodeScreen.submitKey), isTrue);
      await $.enterCode(await Pc.codeFor(manager.email));
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('the owner, 11 Dec 2026: once the code\'s time is past the line says it has expired and Sign in grays, and another code counts again and signs in', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.askForCode(manager.email);
      await $.reach($(SignInCodeScreen.timerKey));
      await Future<void>.delayed(config.codeLifetime);
      await $.says(SignInCodeScreen.timerKey, $.words.signInCodeExpired);
      expect($.isEnabled(SignInCodeScreen.submitKey), isFalse);
      await $.tapOn(SignInCodeScreen.anotherKey);
      await $.until(() => $.isEnabled(SignInCodeScreen.submitKey));
      expect($(SignInCodeScreen.timerKey).text, isNot($.words.signInCodeExpired));
      await $.enterCode(await Pc.codeFor(manager.email));
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('a kept session opens the app at the next start, with no sign-in', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      await $.restartApp();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      expect($(SignInScreen.loginKey), findsNothing);
    });

    phoneCase('started as the phone starts it, the app opens the kept session, and signing out leads to sign-in', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      await $.startAsThePhoneDoes();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      expect($(SignInScreen.loginKey), findsNothing);
      await $.signOutFromTheList();
      await $.reach($(SignInScreen.loginKey));
      await $.restartApp();
      await $.reach($(SignInScreen.loginKey));
    });

    phoneCase('FR-16: without a network a kept session stays open, and work goes on', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      await Pc.cutNetwork();
      await $.restartApp();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      expect($(SignInScreen.loginKey), findsNothing);
    });

    phoneCase('redix-api #190 R6: the code screen names the email the code went to, and another code may be asked for at once', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.askForCode(manager.email);
      await $.saysContaining(SignInCodeScreen.sentKey, manager.email);
      expect($.isEnabled(SignInCodeScreen.anotherKey), isTrue);
      await $.picture('sign-in-code');
    });

    phoneCase('redix-api #190 R6: a wrong code is refused in one line above the code, and the right one still opens the app', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.askForCode(manager.email);
      final code = await Pc.codeFor(manager.email);
      await $.enterCode(code == '0000' ? '1111' : '0000');
      await $.says(SignInCodeScreen.messageKey, $.words.signInCodeWrong);
      expect(find.byKey(SignInCodeScreen.messageKey).hitTestable(), findsOneWidget);
      expect($.tester.getTopLeft(find.byKey(SignInCodeScreen.messageKey)).dy, lessThan($.tester.getTopLeft(find.byKey(SignInCodeScreen.codeKey)).dy));
      await $.enterCode(code);
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
    });

    phoneCase('redix-api #190 R19: an email no account holds gets its account as its code is typed, and a list to start a project from', ($) async {
      await $.startApp();
      await $.signIn('newcomer-${Given.unique()}@example.com');
      await $.reach($(ProjectsScreen.newProjectKey));
    });

    phoneCase('redix-api #190 R17: a person signs in with their mobile, its code sent to their email', ($) async {
      final manager = await Given.manager();
      final mobile = Given.mobile();
      final member = await Given.member(manager, mobile: mobile);
      await $.startApp();
      await $.askForCode(mobile);
      await $.enterCode(await Pc.codeFor(member.email));
      await $.reach($(ProjectsScreen.cardKey(member.projectId)));
    });

    phoneCase('redix-api #126 R2: a person made inactive in his project still signs in, and his list shows it gray, saying so', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await Given.disabled(member, by: manager);
      await $.onTheList(member);
      await $.says(ProjectsScreen.detailsKey(member.projectId), $.words.projectsInactive);
    });

    phoneCase('redix-api #190 R16: what is neither an email nor a mobile is refused in one line above the field, and no code is asked for', ($) async {
      await $.startApp();
      for (final login in ['', 'nobody']) {
        await $.askForCode(login);
        await $.says(SignInScreen.messageKey, $.words.signInInvalidLogin);
        expect($(SignInScreen.loginKey), findsOneWidget);
      }
      expect($.tester.getTopLeft(find.byKey(SignInScreen.messageKey)).dy, lessThan($.tester.getTopLeft(find.byKey(SignInScreen.loginKey)).dy));
    });

    phoneCase('redix-api #126 R4: made inactive while inside his project, the project list replaces it when the app comes back to the screen', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await $.onTheHome(member);
      await Given.disabled(member, by: manager);
      await $.platform.mobile.pressHome();
      await $.platform.mobile.openApp();
      await $.says(ProjectsScreen.detailsKey(member.projectId), $.words.projectsInactive);
    });

    phoneCase('without a network sign-in says there is no connection', ($) async {
      final manager = await Given.manager();
      await $.startApp();
      await $.reach($(SignInScreen.loginKey));
      await Pc.cutNetwork();
      await $.askForCode(manager.email);
      await $.says(SignInScreen.messageKey, $.words.signInNoConnection);
    });

    phoneCase('redix-api #91 R1: a person signs in with their email, in capitals, and lands on their project list', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await $.startApp();
      await $.askForCode(member.email.toUpperCase());
      await $.enterCode(await Pc.codeFor(member.email));
      await $.reach($(ProjectsScreen.cardKey(member.projectId)));
    });

    phoneCase("redix-api #188 R1, R7: on an instance with Google, «أو» and Google's button sit under the code's", ($) async {
      await $.startApp();
      await $.reach($(SignInScreen.googleKey));
      await $.says(SignInScreen.orKey, $.words.signInOr);
      await $.says(SignInScreen.googleKey.label, $.words.signInGoogle);
      expect($.tester.getTopLeft(find.byKey(SignInScreen.googleKey)).dy, greaterThan($.tester.getTopLeft(find.byKey(SignInScreen.sendCodeKey)).dy));
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:patrol/patrol.dart';
import 'package:redix/auth/email_code_screen.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// Starts the app and sends the mobile of a new member, standing on the sheet asking where the code goes.
Future<void> sendAMembersMobile(PatrolIntegrationTester $) async {
  final manager = await Given.manager();
  final mobile = Given.mobile();
  await Given.member(manager, mobile: mobile);
  await $.startApp();
  await $.reach($(SignInScreen.loginKey));
  await $(SignInScreen.loginKey).enterText(mobile);
  await $.tapOn(SignInScreen.sendCodeKey);
  await $.says(SignInScreen.chooseWayKey, $.words.signInChooseChannel);
}

/// Run with both ways on, alone: patrol.ps1 -Package channels -Channels both (redix-api #215 D11). Its own package, so no other run holds it.
void main() {
  phoneClass('Sign in by Telegram or WhatsApp (redix-api #215)', () {
    phoneCase('redix-api #215 R4, R19: with both ways on, a mobile chooses Telegram, and the code screen says where it went, the first-time steps and REDIX\'s bot', ($) async {
      await sendAMembersMobile($);
      await $.says(SignInScreen.byTelegramKey.label, $.words.signInByTelegram);
      await $.tapOn(SignInScreen.byTelegramKey);
      await $.says(EmailCodeScreen.sentKey, $.words.signInCodeSentToTelegram);
      await $.says(EmailCodeScreen.telegramFirstTimeKey, $.words.signInTelegramFirstTime);
      await $.says(EmailCodeScreen.openTelegramKey.label, $.words.signInOpenTelegram);
    });

    phoneCase('redix-api #215 R4, R19: with both ways on, a mobile chooses WhatsApp, and the code screen opens the chat and offers the email', ($) async {
      await sendAMembersMobile($);
      await $.says(SignInScreen.byWhatsAppKey.label, $.words.signInByWhatsApp);
      await $.tapOn(SignInScreen.byWhatsAppKey);
      await $.says(EmailCodeScreen.sentKey, $.words.signInCodeByWhatsApp);
      await $.says(EmailCodeScreen.openWhatsAppKey.label, $.words.signInOpenWhatsApp);
      await $.says(EmailCodeScreen.orEmailKey, $.words.signInOrEmail);
    });
  });
}

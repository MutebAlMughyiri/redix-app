// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:redix/auth/sign_in_code_screen.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/steps.dart';

/// Run with Telegram on, alone: patrol.ps1 -Package channels -Channels telegram (redix-api #215 D11). Its own package, so no other run holds it.
void main() {
  phoneClass('Sign in by Telegram (redix-api #215)', () {
    phoneCase('redix-api #215 R4, R19: with Telegram on, a mobile goes to the code screen with nothing to choose, which says where the code went, the first-time steps and REDIX\'s bot', ($) async {
      final manager = await Given.manager();
      final mobile = Given.mobile();
      await Given.member(manager, mobile: mobile);
      await $.startApp();
      await $.reach($(SignInScreen.loginKey));
      await $(SignInScreen.loginKey).enterText(mobile);
      await $.tapOn(SignInScreen.sendCodeKey);
      await $.says(SignInCodeScreen.sentKey, $.words.signInCodeSentToTelegram);
      await $.says(SignInCodeScreen.telegramFirstTimeKey, $.words.signInTelegramFirstTime);
      await $.says(SignInCodeScreen.openTelegramKey.label, $.words.signInOpenTelegram);
      await $.leavesTheAppBy(SignInCodeScreen.openTelegramKey);
      await $.says(SignInCodeScreen.sentKey, $.words.signInCodeSentToTelegram);
    });
  });
}

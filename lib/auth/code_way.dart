// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../users/person_rules.dart';
import '../words/word_fill.dart';
import '../words/words.dart';

/// How a sign-in's code reaches the person (redix-api #215 R4, R17, D4): an email's by email; a mobile's by Telegram where the instance has its bot, else by
/// its account's email. WhatsApp went (redix-api findings row 556).
enum CodeWay {
  /// To the email typed, or to the email of the account holding the mobile typed.
  email,

  /// To the Telegram chat that shared the mobile with REDIX's bot (R1).
  telegram;

  /// The way [login]'s code goes.
  static CodeWay of(String login) => isMobile(login) && config.offersTelegramSignIn ? telegram : email;

  /// Where [login]'s code went, as the code screen says it in [words].
  String sentLine(Words words, String login) => switch (this) {
    email => isMobile(login) ? words.signInCodeSentForMobile : words.signInCodeSent.fill([loginAsSent(login)]),
    telegram => words.signInCodeSentToTelegram,
  };
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../users/person_rules.dart';
import '../words/word_fill.dart';
import '../words/words.dart';

/// How a sign-in's code reaches the person (redix-api #215 R4, R17, D4): an email's by email; a mobile's by Telegram or WhatsApp where the instance sends it
/// that way, the person choosing only where it sends it both ways, and by email where it sends it neither.
enum CodeWay {
  /// To the email typed, or to the email of the account holding the mobile typed.
  email,

  /// To the Telegram chat that shared the mobile with REDIX's bot (R1).
  telegram,

  /// Back in the WhatsApp chat the person writes to REDIX's number from (R2).
  whatsApp;

  /// The ways [login]'s code may go, Telegram first: more than one only for a mobile where the instance offers both (R4).
  static List<CodeWay> of(String login) {
    final ways = [if (config.offersTelegramSignIn) telegram, if (config.offersWhatsAppSignIn) whatsApp];
    return isMobile(login) && ways.isNotEmpty ? ways : const [email];
  }

  /// Where [login]'s code went, or how to get it, as the code screen says it in [words].
  String sentLine(Words words, String login) => switch (this) {
    email => isMobile(login) ? words.signInCodeSentForMobile : words.signInCodeSent.fill([loginAsSent(login)]),
    telegram => words.signInCodeSentToTelegram,
    whatsApp => words.signInCodeByWhatsApp,
  };

  /// The way's own app mark, beside its choice and its button as Google's G is beside Google's (redix-api #215; the owner, 13 Dec 2026); none for the email.
  Widget get mark => switch (this) {
    email => const SizedBox.shrink(),
    telegram => Image.asset('assets/telegram/telegram.png', width: 18, height: 18),
    whatsApp => Image.asset('assets/whatsapp/whatsapp.png', width: 18, height: 18),
  };
}

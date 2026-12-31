// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'sign_in.dart';
import 'sign_in_code_screen.dart';

/// By Telegram, under the line saying where the code went (redix-api #215 R19, D13): what to do the first time, open REDIX's bot, start it and share the number, and
/// the button that opens the bot.
class TelegramFirstTime extends StatelessWidget {
  /// The steps, opening REDIX's bot through [signIn].
  const TelegramFirstTime({super.key, required this.signIn});

  /// The ways into the session, which open REDIX's bot.
  final SignIn signIn;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppGap.small),
        Text(words.signInTelegramFirstTime, key: SignInCodeScreen.telegramFirstTimeKey, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppGap.small),
        OutlinedButton.icon(
          key: SignInCodeScreen.openTelegramKey,
          onPressed: signIn.openTelegram,
          icon: Image.asset('assets/telegram/telegram.png', width: 18, height: 18),
          label: Text(words.signInOpenTelegram, key: SignInCodeScreen.openTelegramKey.label),
        ),
      ],
    );
  }
}

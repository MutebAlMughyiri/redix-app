// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/local_config.dart';
import '../ui/act_once.dart';
import '../ui/form_button_style.dart';
import '../ui/form_error.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'code_countdown.dart';
import 'code_way.dart';
import 'sign_in.dart';

/// The sign-in code, brought by email or by Telegram, typed to sign in (redix-api findings row 674; UC-002, redix-api #190 R6, R14, R18): where it went, the code, and another one whenever asked for. The arrow goes
/// back to the email. By Telegram, the first-time steps and REDIX's bot stand under the sent line (redix-api #215 R19, D13).
class SignInCodeScreen extends StatefulWidget {
  /// The screen signing in through [signIn] as [login], the email or mobile the code was asked for, on the install [localConfig] names.
  const SignInCodeScreen({super.key, required this.signIn, required this.login, required this.localConfig});

  /// The ways into the session this screen opens.
  final SignIn signIn;

  /// The email or mobile the code was asked for, as it was typed.
  final String login;

  /// What this phone keeps of its own choices, its install among them.
  final LocalConfig localConfig;

  /// The screen's route.
  static const path = '/sign-in/code';

  /// Where the code went.
  static const sentKey = Key('signIn.codeSent');

  /// The code.
  static const codeKey = Key('signIn.code');

  /// The button that signs in.
  static const submitKey = Key('signIn.submit');

  /// The button that sends another code, whenever tapped (the owner, 11 Dec 2026).
  static const anotherKey = Key('signIn.anotherCode');

  /// The line that says how long the code may still be typed, counted down, and then that it has expired (the owner, 11 Dec 2026).
  static const timerKey = Key('signIn.codeTimer');

  /// The line that says why the code was refused.
  static const messageKey = Key('signIn.codeMessage');

  /// By Telegram, what to do the first time: open REDIX's bot, start it and share the number (redix-api #215 R19).
  static const telegramFirstTimeKey = Key('signIn.telegramFirstTime');

  /// By Telegram, the button that opens REDIX's bot.
  static const openTelegramKey = Key('signIn.openTelegram');

  @override
  State<SignInCodeScreen> createState() => _SignInCodeScreenState();
}

class _SignInCodeScreenState extends State<SignInCodeScreen> {
  final _code = TextEditingController();
  var _message = '';

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final refusal = await widget.signIn.withCode(widget.login, widget.localConfig.install, _code.text, Localizations.localeOf(context).languageCode);
    if (refusal.isEmpty) {
      await widget.localConfig.forgetCodeAsked();
    }
    if (mounted) {
      setState(() => _message = refusal);
    }
  }

  /// Another code, asked again the way the last went.
  Future<void> _sendAnother() async {
    final refusal = await widget.signIn.askForCode(widget.login, Localizations.localeOf(context).languageCode);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      unawaited(widget.localConfig.keepCodeAskedFor(widget.login));
    }
    setState(() => _message = refusal);
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final way = CodeWay.of(widget.login);
    return CodeCountdown(
      timeLeft: () => widget.localConfig.codeTimeLeft(config.codeLifetime),
      lineKey: SignInCodeScreen.timerKey,
      builder: (line, open) => ActOnce(
        builder: (once) => Scaffold(
          appBar: AppBar(title: Text(words.signInCodeTitle, key: ScreenTitle.titleKey)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(way.sentLine(words, widget.login), key: SignInCodeScreen.sentKey),
                  if (way == CodeWay.telegram) ...[
                    const SizedBox(height: 8),
                    Text(words.signInTelegramFirstTime, key: SignInCodeScreen.telegramFirstTimeKey, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: SignInCodeScreen.openTelegramKey,
                      onPressed: widget.signIn.openTelegram,
                      icon: Image.asset('assets/telegram/telegram.png', width: 18, height: 18),
                      label: Text(words.signInOpenTelegram, key: SignInCodeScreen.openTelegramKey.label),
                    ),
                  ],
                  const SizedBox(height: 8),
                  line,
                  const SizedBox(height: 16),
                  if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: SignInCodeScreen.messageKey),
                  TextField(
                    key: SignInCodeScreen.codeKey,
                    controller: _code,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(labelText: words.authCode),
                    onSubmitted: (_) => open ? once(_signIn)?.call() : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: SignInCodeScreen.submitKey,
                    onPressed: open ? once(_signIn) : null,
                    style: formButtonStyle,
                    child: Text(words.signInSubmit, key: SignInCodeScreen.submitKey.label),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    key: SignInCodeScreen.anotherKey,
                    onPressed: once(_sendAnother),
                    child: Text(words.signInAnotherCode, key: SignInCodeScreen.anotherKey.label),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

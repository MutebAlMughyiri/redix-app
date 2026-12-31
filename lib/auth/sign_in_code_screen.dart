// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../ui/app_gap.dart';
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
import 'telegram_first_time.dart';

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
                  if (way == CodeWay.telegram) TelegramFirstTime(signIn: widget.signIn),
                  const SizedBox(height: AppGap.small),
                  line,
                  const SizedBox(height: AppGap.large),
                  if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: SignInCodeScreen.messageKey),
                  ..._codeAndSubmit(words, open, once),
                  const SizedBox(height: AppGap.large),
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

  /// The code's field and Sign in, which send it once however often they are tapped, while the code may still be typed ([open]).
  List<Widget> _codeAndSubmit(Words words, bool open, VoidCallback? Function(TapAction? action) once) => [
    TextField(
      key: SignInCodeScreen.codeKey,
      controller: _code,
      autofocus: true,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      decoration: InputDecoration(labelText: words.authCode),
      onSubmitted: (_) => open ? once(_signIn)?.call() : null,
    ),
    const SizedBox(height: AppGap.larger),
    FilledButton(
      key: SignInCodeScreen.submitKey,
      onPressed: open ? once(_signIn) : null,
      style: formButtonStyle,
      child: Text(words.signInSubmit, key: SignInCodeScreen.submitKey.label),
    ),
  ];
}

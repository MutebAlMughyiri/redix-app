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
import 'session.dart';

/// The code the email brought, typed to sign in (UC-002, redix-api #190 R6, R14, R18): where it went, the code, and another one whenever asked for. The arrow goes
/// back to the email. By Telegram, the first-time steps and REDIX's bot stand under the sent line; by WhatsApp, the chat the person writes from to get the code, which
/// another code opens again, and the email offered instead (redix-api #215 R19, D13).
class EmailCodeScreen extends StatefulWidget {
  /// The screen signing in to [session] as [login], the email or mobile the code was asked for, on the install [localConfig] names.
  const EmailCodeScreen({super.key, required this.session, required this.login, required this.localConfig});

  /// The session this screen opens.
  final Session session;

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

  /// By WhatsApp, the button that opens the chat with REDIX's number, the message written.
  static const openWhatsAppKey = Key('signIn.openWhatsApp');

  /// By WhatsApp, the line offering the email when no message comes (redix-api #215 R19).
  static const orEmailKey = Key('signIn.orEmail');

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _code = TextEditingController();
  var _message = '';

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final refusal = await widget.session.signIn(widget.login, widget.localConfig.install, _code.text);
    if (refusal.isEmpty) {
      await widget.localConfig.forgetCodeAsked();
    }
    if (mounted) {
      setState(() => _message = refusal);
    }
  }

  /// Another code the way the last went: asked again, or by WhatsApp the chat opened again, since each message sent brings one back (redix-api #215 R2).
  Future<void> _sendAnother() async {
    final way = widget.localConfig.codeWay;
    final language = Localizations.localeOf(context).languageCode;
    final refusal = way == CodeWay.whatsApp ? '' : await widget.session.askForCode(widget.login, language);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      unawaited(widget.localConfig.keepCodeAskedFor(widget.login, way));
    }
    if (way == CodeWay.whatsApp) {
      unawaited(widget.session.openWhatsApp(language));
    }
    setState(() => _message = refusal);
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final way = widget.localConfig.codeWay;
    return CodeCountdown(
      timeLeft: () => widget.localConfig.codeTimeLeft(config.codeLifetime),
      lineKey: EmailCodeScreen.timerKey,
      builder: (line, open) => ActOnce(
        builder: (once) => Scaffold(
          appBar: AppBar(title: Text(words.signInCodeTitle, key: ScreenTitle.titleKey)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(way.sentLine(words, widget.login), key: EmailCodeScreen.sentKey),
                  if (way == CodeWay.telegram) ...[
                    const SizedBox(height: 8),
                    Text(words.signInTelegramFirstTime, key: EmailCodeScreen.telegramFirstTimeKey, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: EmailCodeScreen.openTelegramKey,
                      onPressed: widget.session.openTelegram,
                      icon: CodeWay.telegram.mark,
                      label: Text(words.signInOpenTelegram, key: EmailCodeScreen.openTelegramKey.label),
                    ),
                  ],
                  if (way == CodeWay.whatsApp) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: EmailCodeScreen.openWhatsAppKey,
                      onPressed: () => widget.session.openWhatsApp(Localizations.localeOf(context).languageCode),
                      style: formButtonStyle,
                      icon: CodeWay.whatsApp.mark,
                      label: Text(words.signInOpenWhatsApp, key: EmailCodeScreen.openWhatsAppKey.label),
                    ),
                  ],
                  const SizedBox(height: 8),
                  line,
                  const SizedBox(height: 16),
                  if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: EmailCodeScreen.messageKey),
                  TextField(
                    key: EmailCodeScreen.codeKey,
                    controller: _code,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(labelText: words.authCode),
                    onSubmitted: (_) => open ? once(_signIn)?.call() : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: EmailCodeScreen.submitKey,
                    onPressed: open ? once(_signIn) : null,
                    style: formButtonStyle,
                    child: Text(words.signInSubmit, key: EmailCodeScreen.submitKey.label),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    key: EmailCodeScreen.anotherKey,
                    onPressed: once(_sendAnother),
                    child: Text(words.signInAnotherCode, key: EmailCodeScreen.anotherKey.label),
                  ),
                  if (way == CodeWay.whatsApp) Text(words.signInOrEmail, key: EmailCodeScreen.orEmailKey, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

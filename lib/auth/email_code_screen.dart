// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';

import '../config/local_config.dart';
import '../ui/act_once.dart';
import '../ui/form_button_style.dart';
import '../ui/form_error.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../users/person_rules.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'session.dart';

/// The code the email brought, typed to sign in (UC-002, redix-api #190 R6, R14, R18): where it went, the code, and another one once the last is a minute old (B1). The
/// arrow goes back to the email.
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

  /// How many seconds a code waits before another may be asked for (B1).
  static const anotherWaits = 60;

  /// Where the code went.
  static const sentKey = Key('signIn.codeSent');

  /// The code.
  static const codeKey = Key('signIn.code');

  /// The button that signs in.
  static const submitKey = Key('signIn.submit');

  /// The button that sends another code, counting down until it may.
  static const anotherKey = Key('signIn.anotherCode');

  /// The line that says why the code was refused.
  static const messageKey = Key('signIn.codeMessage');

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _code = TextEditingController();
  var _message = '';
  late Timer _countDown;

  @override
  void initState() {
    super.initState();
    _startCountDown();
  }

  @override
  void dispose() {
    _countDown.cancel();
    _code.dispose();
    super.dispose();
  }

  /// Counts the minute after a code down. A timer's ticks count the seconds the phone slept through too.
  void _startCountDown() => _countDown = Timer.periodic(const Duration(seconds: 1), (timer) {
    setState(() {});
    if (_left <= 0) {
      timer.cancel();
    }
  });

  /// The seconds left before another code may be asked for.
  int get _left => EmailCodeScreen.anotherWaits - _countDown.tick;

  Future<void> _signIn() async {
    final refusal = await widget.session.signIn(widget.login, widget.localConfig.install, _code.text);
    if (refusal.isEmpty) {
      await widget.localConfig.forgetCodeAsked();
    }
    if (mounted) {
      setState(() => _message = refusal);
    }
  }

  Future<void> _sendAnother() async {
    final refusal = await widget.session.askForCode(widget.login, widget.localConfig.install, Localizations.localeOf(context).languageCode);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      unawaited(widget.localConfig.keepCodeAskedFor(widget.login));
    }
    setState(() {
      _message = refusal;
      if (refusal.isEmpty) {
        _startCountDown();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final waits = _countDown.isActive;
    return ActOnce(builder: (once) => Scaffold(
      appBar: AppBar(title: Text(words.signInCodeTitle, key: ScreenTitle.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isMobile(widget.login) ? words.signInCodeSentForMobile : words.signInCodeSent.fill([loginAsSent(widget.login)]), key: EmailCodeScreen.sentKey),
              const SizedBox(height: 16),
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: EmailCodeScreen.messageKey),
              TextField(
                key: EmailCodeScreen.codeKey,
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: InputDecoration(labelText: words.authCode),
                onSubmitted: (_) => once(_signIn)?.call(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: EmailCodeScreen.submitKey,
                onPressed: once(_signIn),
                style: formButtonStyle,
                child: Text(words.signInSubmit, key: EmailCodeScreen.submitKey.label),
              ),
              const SizedBox(height: 16),
              TextButton(
                key: EmailCodeScreen.anotherKey,
                onPressed: once(waits ? null : _sendAnother),
                child: Text(
                  waits ? words.signInAnotherCodeIn.fill(['0:${'$_left'.padLeft(2, '0')}']) : words.signInAnotherCode,
                  key: EmailCodeScreen.anotherKey.label,
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

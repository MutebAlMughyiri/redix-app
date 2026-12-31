// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../ui/app_gap.dart';
import 'dart:async';

import '../ui/form_error.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../config/local_config.dart';
import '../ui/part_keys.dart';
import '../words/app_language.dart';
import '../words/language_switch.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'google_sign_in_button.dart';
import 'login_field.dart';
import 'sign_in_agreement.dart';
import 'sign_in_code_screen.dart';
import 'session.dart';
import 'sign_in.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';
import '../ui/app_version.dart';
import '../config/app_config.dart';

/// The sign-in screen (UC-002, تسجيل الدخول): an email or a mobile, to which a code is sent (redix-api #190 R1, R16), with a fingerprint or face beside it on a phone that uses them (UC-011, R10), and Google's smaller button under it, the second way in, where the instance offers it (R20). The language choice is at the top, so it can be read before signing in (UC-004). A refusal shows as one line.
class SignInScreen extends StatefulWidget {
  /// The screen, signing in to [session] through [signIn], in the language [language] holds, on the install [localConfig] names.
  const SignInScreen({super.key, required this.session, required this.signIn, required this.language, required this.localConfig});

  /// The session this screen opens.
  final Session session;

  /// The ways into it.
  final SignIn signIn;

  /// The language choice; once signed in, the language is chosen in Settings.
  final AppLanguage language;

  /// What this phone keeps of its own choices, its install among them.
  final LocalConfig localConfig;

  /// The screen's route.
  static const path = '/sign-in';

  /// The app's logo, at the top of the screen.
  static const logoKey = Key('signIn.logo');

  /// The app's name, under the logo.
  static const titleKey = Key('signIn.title');

  /// The email or mobile.
  static const loginKey = Key('signIn.login');

  /// The button that sends the code.
  static const sendCodeKey = Key('signIn.sendCode');

  /// The line under the code's button, for everyone: signing in agrees to the terms of use and the privacy policy, each name a link to its page
  /// (redix-api findings row 441).
  static const agreementKey = Key('signIn.agreement');

  /// The line between the code's button and Google's.
  static const orKey = Key('signIn.or');

  /// The button that signs in with a Google account, where the instance offers it (redix-api #188 R1, R7).
  static const googleKey = Key('signIn.google');

  /// The icon beside the email or mobile that asks for the fingerprint or face (redix-api #190 R10).
  static const unlockKey = Key('signIn.unlock');

  /// The line that says why sign-in was refused, or why the last session ended.
  static const messageKey = Key('signIn.message');

  /// What to do.
  static const hintKey = Key('signIn.hint');

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _login = TextEditingController();
  var _message = '';

  /// A code asked for on this phone that may still be typed opens its screen again, over this one with its email or mobile as typed, so the arrow comes back
  /// to it (redix-api findings row 445); otherwise a phone that keeps a session asks for the fingerprint or face.
  @override
  void initState() {
    super.initState();
    final waiting = widget.localConfig.loginWaitingForCode(config.codeLifetime);
    if (waiting.isNotEmpty) {
      _login.text = waiting;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(context.push(SignInCodeScreen.path, extra: waiting));
        }
      });
    } else if (widget.session.canUnlock) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    _login.dispose();
    super.dispose();
  }

  /// Nothing waits on the prompt, so the code works whatever it does.
  Future<void> _unlock() async {
    final passed = await widget.session.unlock(Words.of(context));
    if (!passed && mounted) {
      setState(() => _message = widget.session.canUnlock ? WordKey.biometricsFailed : WordKey.biometricsUseCode);
    }
  }

  /// Asks for the code, which goes by Telegram or by email as the API decides (redix-api #215 R4), and opens the screen it is typed on once asked.
  Future<void> _sendCode() async {
    final refusal = await widget.signIn.askForCode(_login.text, Localizations.localeOf(context).languageCode);
    if (!mounted) {
      return;
    }
    setState(() => _message = refusal);
    if (refusal.isEmpty) {
      unawaited(widget.localConfig.keepCodeAskedFor(_login.text));
      unawaited(context.push(SignInCodeScreen.path, extra: _login.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return ActOnce(builder: (once) => Scaffold(
      bottomNavigationBar: const SafeArea(child: AppVersion()),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: AlignmentDirectional.centerEnd, child: LanguageSwitch(language: widget.language)),
              const SizedBox(height: AppGap.large),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset('assets/icon/icon.png', key: SignInScreen.logoKey, height: 72, cacheHeight: (72 * MediaQuery.devicePixelRatioOf(context)).round()),
                ),
              ),
              const SizedBox(height: AppGap.large),
              Text(words.appTitle, key: SignInScreen.titleKey, style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppGap.small),
              Text(words.signInHint, key: SignInScreen.hintKey, style: theme.textTheme.bodyLarge),
              const SizedBox(height: AppGap.largest),
              ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) {
                  final message = _message.isEmpty ? widget.session.notice : _message;
                  return message.isEmpty ? const SizedBox.shrink() : FormError(text: words.text(message), textKey: SignInScreen.messageKey);
                },
              ),
              LoginField(login: _login, session: widget.session, onSubmitted: () => once(_sendCode)?.call(), onUnlock: _unlock),
              const SizedBox(height: AppGap.larger),
              FilledButton(
                key: SignInScreen.sendCodeKey,
                onPressed: once(_sendCode),
                style: formButtonStyle,
                child: Text(words.signInSendCode, key: SignInScreen.sendCodeKey.label),
              ),
              const SizedBox(height: AppGap.medium),
              const SignInAgreement(),
              GoogleSignInButton(signIn: widget.signIn),
            ],
          ),
        ),
      ),
    ));
  }
}

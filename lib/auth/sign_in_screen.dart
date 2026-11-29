// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../ui/form_error.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/new_project_screen.dart';
import '../ui/part_keys.dart';
import '../words/app_language.dart';
import '../words/language_switch.dart';
import '../words/words.dart';
import 'forgot_password_screen.dart';
import 'session.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';
import '../ui/app_version.dart';
import '../config/app_config.dart';
import '../ui/app_color.dart';

/// The sign-in screen (UC-002, تسجيل الدخول): username and password, or a fingerprint or face on a phone that uses them (UC-011), with the language choice at the top so it can be read before signing in (UC-004). A refusal shows as one line that never says which field was wrong (AC-01.2). «نسيت كلمة المرور؟» opens the reset by a code to the account's email (redix-api #127, AC-02.6).
class SignInScreen extends StatefulWidget {
  /// The screen, signing in to [session], in the language [language] holds.
  const SignInScreen({super.key, required this.session, required this.language});

  /// The session this screen opens.
  final Session session;

  /// The language choice; once signed in, the language is chosen in Settings.
  final AppLanguage language;

  /// The screen's route.
  static const path = '/sign-in';

  /// The app's logo, at the top of the screen.
  static const logoKey = Key('signIn.logo');

  /// The app's name, under the logo.
  static const titleKey = Key('signIn.title');

  /// The username field.
  static const usernameKey = Key('signIn.username');

  /// The password field.
  static const passwordKey = Key('signIn.password');

  /// The sign-in button.
  static const submitKey = Key('signIn.submit');

  /// The line between the password and the other ways in: the fingerprint or face, and Google.
  static const orKey = Key('signIn.or');

  /// The button that signs in with a Google account, where the instance offers it (redix-api #188 R1, R7).
  static const googleKey = Key('signIn.google');

  /// The button that asks for the fingerprint or face.
  static const unlockKey = Key('signIn.unlock');

  /// The link to register a new project.
  static const registerKey = Key('signIn.register');

  /// The line that says why sign-in was refused, or why the last session ended.
  static const messageKey = Key('signIn.message');

  /// What to do.
  static const hintKey = Key('signIn.hint');

  /// The link «نسيت كلمة المرور؟», which resets a forgotten password with a code by email (redix-api #127).
  static const forgotKey = Key('signIn.forgot');

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  var _message = '';

  @override
  void initState() {
    super.initState();
    if (widget.session.canUnlock) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Nothing waits on the prompt, so the password form works whatever it does.
  Future<void> _unlock() async {
    final passed = await widget.session.unlock(Words.of(context));
    if (!passed && mounted) {
      setState(() => _message = widget.session.canUnlock ? 'biometrics.failed' : 'biometrics.usePassword');
    }
  }

  Future<void> _signIn() async {
    final refusal = await widget.session.signIn(_username.text.trim(), _password.text);
    if (mounted) {
      setState(() => _message = refusal);
    }
  }

  /// «أو» and the other ways in under it, when there are any: the fingerprint or face on a phone that uses them, then Google where the instance offers it.
  Widget _otherWays(Words words, ThemeData theme) {
    final unlocks = widget.session.canUnlock;
    final google = config.offersGoogleSignIn;
    if (!unlocks && !google) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(words.signInOr, key: SignInScreen.orKey, style: theme.textTheme.bodySmall),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          if (unlocks)
            OutlinedButton(
              key: SignInScreen.unlockKey,
              onPressed: _unlock,
              style: formButtonStyle,
              child: Text(words.biometricsSignIn, key: SignInScreen.unlockKey.label),
            ),
          if (google)
            OutlinedButton.icon(
              key: SignInScreen.googleKey,
              onPressed: () => widget.session.beginGoogleSignIn(Localizations.localeOf(context).languageCode),
              style: formButtonStyle.merge(
                OutlinedButton.styleFrom(
                  backgroundColor: AppColor.googleSurface.of(context),
                  foregroundColor: AppColor.onGoogleSurface.of(context),
                  side: BorderSide(color: AppColor.googleEdge.of(context)),
                ),
              ),
              icon: Image.asset('assets/google/g.png', width: 18, height: 18),
              label: Text(words.signInGoogle, key: SignInScreen.googleKey.label),
            ),
        ],
      ),
    );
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
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset('assets/icon/icon.png', key: SignInScreen.logoKey, height: 72, cacheHeight: (72 * MediaQuery.devicePixelRatioOf(context)).round()),
                ),
              ),
              const SizedBox(height: 16),
              Text(words.appTitle, key: SignInScreen.titleKey, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(words.signInHint, key: SignInScreen.hintKey, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 32),
              ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) {
                  final message = _message.isEmpty ? widget.session.notice : _message;
                  return message.isEmpty ? const SizedBox.shrink() : FormError(text: words.text(message), textKey: SignInScreen.messageKey);
                },
              ),
              TextField(
                key: SignInScreen.usernameKey,
                controller: _username,
                decoration: InputDecoration(labelText: words.signInUsername),
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextField(
                key: SignInScreen.passwordKey,
                controller: _password,
                decoration: InputDecoration(labelText: words.signInPassword),
                autofillHints: const [AutofillHints.password],
                obscureText: true,
                onSubmitted: (_) => once(_signIn)?.call(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: SignInScreen.submitKey,
                onPressed: once(_signIn),
                style: formButtonStyle,
                child: Text(words.signInSubmit, key: SignInScreen.submitKey.label),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([widget.session, config]),
                builder: (context, _) => _otherWays(words, theme),
              ),
              const SizedBox(height: 16),
              TextButton(key: SignInScreen.registerKey, onPressed: () => context.push(NewProjectScreen.registerPath), child: Text(words.signInRegisterProject, key: SignInScreen.registerKey.label)),
              TextButton(key: SignInScreen.forgotKey, onPressed: () => context.push(ForgotPasswordScreen.path), child: Text(words.authForgotPassword, key: SignInScreen.forgotKey.label)),
            ],
          ),
        ),
      ),
    ));
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import '../ui/form_error.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../config/local_config.dart';
import '../legal/legal_page.dart';
import '../ui/part_keys.dart';
import '../words/app_language.dart';
import '../words/language_switch.dart';
import '../words/words.dart';
import 'code_way.dart';
import 'email_code_screen.dart';
import 'session.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';
import '../ui/app_version.dart';
import '../config/app_config.dart';
import '../ui/app_color.dart';

/// The sign-in screen (UC-002, تسجيل الدخول): an email or a mobile, to which a code is sent (redix-api #190 R1, R16), with a fingerprint or face beside it on a phone that uses them (UC-011, R10), and Google's smaller button under it, the second way in, where the instance offers it (R20). The language choice is at the top, so it can be read before signing in (UC-004). A refusal shows as one line.
class SignInScreen extends StatefulWidget {
  /// The screen, signing in to [session], in the language [language] holds, on the install [localConfig] names.
  const SignInScreen({super.key, required this.session, required this.language, required this.localConfig});

  /// The session this screen opens.
  final Session session;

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

  /// The sheet's question where a mobile's code goes, while the instance sends it both by Telegram and by WhatsApp (redix-api #215 R4).
  static const chooseWayKey = Key('signIn.chooseChannel');

  /// The sheet's choice of Telegram.
  static const byTelegramKey = Key('signIn.byTelegram');

  /// The sheet's choice of WhatsApp.
  static const byWhatsAppKey = Key('signIn.byWhatsApp');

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
          unawaited(context.push(EmailCodeScreen.path, extra: waiting));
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
      setState(() => _message = widget.session.canUnlock ? 'biometrics.failed' : 'biometrics.useCode');
    }
  }

  /// Asks for the code the way it goes, the person choosing where the instance sends it both ways (redix-api #215 R4), and opens the screen it is typed on once
  /// asked. By WhatsApp nothing is asked here: the code comes back once the person writes from the code screen (R2).
  Future<void> _sendCode() async {
    final ways = CodeWay.of(_login.text);
    final way = ways.length == 1 ? ways.single : await _chooseWay();
    if (way == null || !mounted) {
      return;
    }
    final refusal = way == CodeWay.whatsApp ? '' : await widget.session.askForCode(_login.text, Localizations.localeOf(context).languageCode);
    if (!mounted) {
      return;
    }
    setState(() => _message = refusal);
    if (refusal.isEmpty) {
      unawaited(widget.localConfig.keepCodeAskedFor(_login.text, way));
      unawaited(context.push(EmailCodeScreen.path, extra: _login.text));
    }
  }

  /// Material's bottom sheet asking where the code goes, Telegram or WhatsApp; nothing when closed without a choice.
  Future<CodeWay?> _chooseWay() {
    final words = Words.of(context);
    return showModalBottomSheet<CodeWay>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(words.signInChooseChannel, key: SignInScreen.chooseWayKey, style: Theme.of(sheet).textTheme.titleMedium)),
            ListTile(
              key: SignInScreen.byTelegramKey,
              leading: CodeWay.telegram.mark,
              title: Text(words.signInByTelegram, key: SignInScreen.byTelegramKey.label),
              onTap: () => Navigator.pop(sheet, CodeWay.telegram),
            ),
            ListTile(
              key: SignInScreen.byWhatsAppKey,
              leading: CodeWay.whatsApp.mark,
              title: Text(words.signInByWhatsApp, key: SignInScreen.byWhatsAppKey.label),
              onTap: () => Navigator.pop(sheet, CodeWay.whatsApp),
            ),
          ],
        ),
      ),
    );
  }

  /// The agreement line: its word cut at its places, the terms of use in {0} and the privacy policy in {1}, each a link that opens its page.
  Widget _agreement(Words words, ThemeData theme) {
    final pieces = words.signInAgreement.split(RegExp(r'\{\d\}'));
    const pages = [LegalPage.terms, LegalPage.privacy];
    return Text.rich(
      key: SignInScreen.agreementKey,
      style: theme.textTheme.bodySmall,
      TextSpan(
        children: [
          for (final (index, piece) in pieces.indexed) ...[
            TextSpan(text: piece),
            if (index < pieces.length - 1 && index < pages.length)
              WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: _link(words, theme, pages[index])),
          ],
        ],
      ),
    );
  }

  Widget _link(Words words, ThemeData theme, LegalPage page) => InkWell(
    key: page.key,
    onTap: page.open,
    child: Text(words.text(page.wordKey), key: page.key.label, style: theme.textTheme.bodySmall?.copyWith(color: AppColor.link.of(context))),
  );

  /// «أو» and Google's button, where the instance offers it.
  List<Widget> _google(Words words, ThemeData theme) => [
    const SizedBox(height: 16),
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
    const SizedBox(height: 16),
    OutlinedButton.icon(
      key: SignInScreen.googleKey,
      onPressed: () => widget.session.beginGoogleSignIn(Localizations.localeOf(context).languageCode),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColor.googleSurface.of(context),
        foregroundColor: AppColor.onGoogleSurface.of(context),
        side: BorderSide(color: AppColor.googleEdge.of(context)),
      ),
      icon: Image.asset('assets/google/g.png', width: 18, height: 18),
      label: Text(words.signInGoogle, key: SignInScreen.googleKey.label),
    ),
  ];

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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: SignInScreen.loginKey,
                      controller: _login,
                      autocorrect: false,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username],
                      decoration: InputDecoration(labelText: words.signInEmailOrMobile),
                      onSubmitted: (_) => once(_sendCode)?.call(),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: widget.session,
                    builder: (context, _) => widget.session.canUnlock
                        ? IconButton(key: SignInScreen.unlockKey, icon: Icon(Icons.fingerprint, key: SignInScreen.unlockKey.icon), tooltip: words.signInFingerprint, onPressed: _unlock)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: SignInScreen.sendCodeKey,
                onPressed: once(_sendCode),
                style: formButtonStyle,
                child: Text(words.signInSendCode, key: SignInScreen.sendCodeKey.label),
              ),
              const SizedBox(height: 12),
              _agreement(words, theme),
              ListenableBuilder(
                listenable: config,
                builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (config.offersGoogleSignIn) ..._google(words, theme)]),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

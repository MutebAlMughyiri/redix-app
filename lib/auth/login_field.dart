// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../words/words.dart';
import 'session.dart';
import 'sign_in_screen.dart';

/// The email or mobile a sign-in code is sent to (UC-002, redix-api #190 R1, R16), with the fingerprint or face beside it on a phone that keeps a session it can
/// unlock (UC-011, R10).
class LoginField extends StatelessWidget {
  /// The field typed into [login], sending through [onSubmitted], with the fingerprint or face calling [onUnlock] while [session] can be unlocked.
  const LoginField({super.key, required this.login, required this.session, required this.onSubmitted, required this.onUnlock});

  /// What is typed, which the screen keeps and sends.
  final TextEditingController login;

  /// The session, which says whether the fingerprint or face can open it.
  final Session session;

  /// Sends the code, as the keyboard's done does.
  final VoidCallback onSubmitted;

  /// Asks for the fingerprint or face.
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: SignInScreen.loginKey,
            controller: login,
            autocorrect: false,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            decoration: InputDecoration(labelText: words.signInEmailOrMobile),
            onSubmitted: (_) => onSubmitted(),
          ),
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) => session.canUnlock
              ? IconButton(key: SignInScreen.unlockKey, icon: Icon(Icons.fingerprint, key: SignInScreen.unlockKey.icon), tooltip: words.signInFingerprint, onPressed: onUnlock)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

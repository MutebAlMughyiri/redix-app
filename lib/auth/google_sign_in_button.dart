// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../ui/app_color.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'sign_in.dart';
import 'sign_in_screen.dart';

/// Google's smaller button under the code's, the second way in (redix-api #190 R20, #188 R1, R7), with «أو» on a line above it; both only where the instance offers
/// it, and nothing where it does not.
class GoogleSignInButton extends StatelessWidget {
  /// The button that begins signing in with Google through [signIn].
  const GoogleSignInButton({super.key, required this.signIn});

  /// The ways into the session, Google's among them.
  final SignIn signIn;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: config,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (config.offersGoogleSignIn) ...[
            const SizedBox(height: AppGap.large),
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
            const SizedBox(height: AppGap.large),
            OutlinedButton.icon(
              key: SignInScreen.googleKey,
              onPressed: () => signIn.beginGoogleSignIn(Localizations.localeOf(context).languageCode),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColor.googleSurface.of(context),
                foregroundColor: AppColor.onGoogleSurface.of(context),
                side: BorderSide(color: AppColor.googleEdge.of(context)),
              ),
              icon: Image.asset('assets/google/g.png', width: 18, height: 18),
              label: Text(words.signInGoogle, key: SignInScreen.googleKey.label),
            ),
          ],
        ],
      ),
    );
  }
}

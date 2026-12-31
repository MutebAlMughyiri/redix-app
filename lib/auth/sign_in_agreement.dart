// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../legal/legal_page.dart';
import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'sign_in_screen.dart';

/// The line under the code's button, for everyone (redix-api findings row 441): signing in agrees to the terms of use and the privacy policy, each name a link that
/// opens its page.
class SignInAgreement extends StatelessWidget {
  /// The agreement line.
  const SignInAgreement({super.key});

  Widget _link(BuildContext context, Words words, ThemeData theme, LegalPage page) => InkWell(
    key: page.key,
    onTap: page.open,
    child: Text(words.text(page.wordKey), key: page.key.label, style: theme.textTheme.bodySmall?.copyWith(color: AppColor.link.of(context))),
  );

  /// Its word cut at its places, the terms of use in {0} and the privacy policy in {1}, each a link.
  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final pieces = words.signInAgreement.pieces;
    const pages = [LegalPage.terms, LegalPage.privacy];
    return Text.rich(
      key: SignInScreen.agreementKey,
      style: theme.textTheme.bodySmall,
      TextSpan(
        children: [
          for (final (index, piece) in pieces.indexed) ...[
            TextSpan(text: piece),
            if (index < pieces.length - 1 && index < pages.length)
              WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: _link(context, words, theme, pages[index])),
          ],
        ],
      ),
    );
  }
}

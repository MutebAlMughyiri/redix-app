// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../ui/app_color.dart';
import '../ui/app_version.dart';
import '../ui/bottom_button.dart';
import '../words/words.dart';

/// What a build below its instance's appMinimumBuild opens, and nothing else: why it must be updated, and the button that opens the instance's update link
/// (redix-app #129 R1, R4). Back leaves the app, as on any first screen (D5); nothing kept on the phone is touched (R6).
class UpdateScreen extends StatelessWidget {
  /// The update screen.
  const UpdateScreen({super.key});

  /// The screen's route.
  static const path = '/update';

  /// The screen's title.
  static const titleKey = Key('update.title');

  /// Why the build must be updated.
  static const whyKey = Key('update.why');

  /// Why Update is gray, while the instance names no update link.
  static const noLinkKey = Key('update.noLink');

  /// The button that opens the update link.
  static const updateKey = Key('update.button');

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: config,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(words.updateTitle, key: titleKey, style: theme.textTheme.headlineMedium),
                Text(words.updateWhy, key: whyKey, style: theme.textTheme.bodyLarge),
                if (config.updateLink.isEmpty) Text(words.updateNoLink, key: noLinkKey, style: theme.textTheme.bodyMedium?.copyWith(color: AppColor.quiet.of(context))),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BottomButton(
              buttonKey: updateKey,
              label: words.updateButton,
              onPressed: () => launchUrl(Uri.parse(config.updateLink), mode: LaunchMode.externalApplication),
              reason: config.updateLink.isEmpty ? words.updateNoLink : '',
            ),
            const AppVersion(),
          ],
        ),
      ),
    );
  }
}

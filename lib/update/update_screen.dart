// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../config/store.dart';
import '../ui/app_version.dart';
import '../ui/bottom_button.dart';
import '../words/words.dart';

/// What a build below its instance's appMinimumBuild opens, and nothing else: why it must be updated, and the button that opens REDIX's page in the store
/// the phone updates from (redix-app #129 R1, #139 R2). Back leaves the app, as on any first screen (#129 D5); nothing kept on the phone is touched (#129 R6).
class UpdateScreen extends StatelessWidget {
  /// The update screen.
  const UpdateScreen({super.key});

  /// The screen's route.
  static const path = '/update';

  /// The screen's title.
  static const titleKey = Key('update.title');

  /// Why the build must be updated.
  static const whyKey = Key('update.why');

  /// The button that opens the store's page.
  static const updateKey = Key('update.button');

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(words.updateTitle, key: titleKey, style: theme.textTheme.headlineMedium),
              Text(words.updateWhy, key: whyKey, style: theme.textTheme.bodyLarge),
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
            onPressed: () async => launchUrl(Uri.parse(config.linkTo(await Store.ofThisPhone())), mode: LaunchMode.externalApplication),
          ),
          const AppVersion(),
        ],
      ),
    );
  }
}

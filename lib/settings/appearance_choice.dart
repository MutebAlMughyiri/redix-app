// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../config/local_config.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Appearance in Settings (redix-app #87, #97): its heading and the choice of System, Light or Dark for this phone, kept in [LocalConfig], which redraws every
/// screen at once.
class AppearanceChoice extends StatelessWidget {
  /// The choice kept in [localConfig].
  const AppearanceChoice({super.key, required this.localConfig});

  /// This phone's choices, where the appearance is kept.
  final LocalConfig localConfig;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: SharedSettingsScreen.appearanceKey,
          title: Text(words.sharedSettingsAppearance, key: SharedSettingsScreen.appearanceKey.title),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SegmentedButton<ThemeMode>(
            key: SharedSettingsScreen.themeChoiceKey,
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(words.sharedSettingsThemeSystem, key: SharedSettingsScreen.themeSystemKey)),
              ButtonSegment(value: ThemeMode.light, label: Text(words.sharedSettingsThemeLight, key: SharedSettingsScreen.themeLightKey)),
              ButtonSegment(value: ThemeMode.dark, label: Text(words.sharedSettingsThemeDark, key: SharedSettingsScreen.themeDarkKey)),
            ],
            selected: {localConfig.themeMode},
            onSelectionChanged: (chosen) => localConfig.chooseThemeMode(chosen.single),
          ),
        ),
      ],
    );
  }
}

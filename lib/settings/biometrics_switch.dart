// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/part_keys.dart';
import '../ui/refusal_text.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Fingerprint or face in Settings (UC-011): the switch that turns it on and off for this phone, and under it why it did not change, when it did not.
class BiometricsSwitch extends StatelessWidget {
  /// The switch, on while [usesBiometrics], calling [onChanged] when tapped, over [message] when it says why it did not change.
  const BiometricsSwitch({super.key, required this.usesBiometrics, required this.message, required this.onChanged});

  /// Whether this phone signs in with fingerprint or face.
  final bool usesBiometrics;

  /// The word key of why fingerprint or face did not change; empty while nothing went wrong.
  final String message;

  /// Turns it on or off.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: SharedSettingsScreen.biometricsKey,
          title: Text(words.signInFingerprint, key: SharedSettingsScreen.biometricsKey.title),
          subtitle: Text(words.biometricsHint, key: SharedSettingsScreen.biometricsKey.subtitle),
          value: usesBiometrics,
          onChanged: onChanged,
        ),
        if (message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: refusalText(context, words.text(message), SharedSettingsScreen.biometricsMessageKey),
          ),
      ],
    );
  }
}

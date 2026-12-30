// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../ui/app_color.dart';
import '../ui/confirm_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'shared_settings_screen.dart';

/// Sign out, in Settings' header beside its title (UC-062, the owner, 30 Dec 2026): it asks first, then ends the session.
class SignOutButton extends StatelessWidget {
  /// The button that signs out of [session].
  const SignOutButton({super.key, required this.session});

  /// The session it ends.
  final Session session;

  void _askToSignOut(BuildContext context) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: words.myAccountSignOutQuestion,
        explanation: words.myAccountSignOutExplain,
        confirmLabel: words.myAccountSignOut,
        onConfirm: session.signOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TextButton(
    key: SharedSettingsScreen.signOutKey,
    style: TextButton.styleFrom(foregroundColor: AppColor.refusal.of(context)),
    onPressed: () => _askToSignOut(context),
    child: Text(Words.of(context).myAccountSignOut, key: SharedSettingsScreen.signOutKey.title),
  );
}

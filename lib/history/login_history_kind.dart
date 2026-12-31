// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

/// What a line of «سجلي» says happened to one's login, each knowing its word and its icon (redix-api #86, R9).
enum LoginHistoryKind {
  /// Signed in with a code.
  signIn(Icons.login),

  /// Signed in with the fingerprint or face.
  fingerprint(Icons.fingerprint),

  /// Signed in with Google.
  google(Icons.login),

  /// Signed out.
  signOut(Icons.logout),

  /// Fingerprint or face sign-in was turned on.
  biometricsOn(Icons.fingerprint),

  /// Fingerprint or face sign-in was turned off.
  biometricsOff(Icons.fingerprint),

  /// The login was made.
  created(Icons.person_add_alt_outlined),

  /// The name, mobile or email changed.
  changed(Icons.manage_accounts_outlined);

  const LoginHistoryKind(this.icon);

  /// What shows beside its line.
  final IconData icon;

  /// The key of the word saying it.
  String get wordKey => 'history.login.$name';
}

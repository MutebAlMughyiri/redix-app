// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../words/words.dart';

/// The two pages the API serves to anyone, in Arabic and English (redix-api #143 R3, R4, R7): opened in the phone's browser, so the app shows
/// the one copy the stores link to and never keeps a second.
enum LegalPage {
  /// The privacy policy: what REDIX keeps about a person, why, where, how long, who sees it, and how to ask for its removal.
  privacy('/privacy', 'legal.privacy'),

  /// The terms of use of the app as installed.
  terms('/terms', 'legal.terms');

  const LegalPage(this.path, this.wordKey);

  /// Where the API serves it.
  final String path;

  /// The word key of its name, which also keys whatever opens it.
  final String wordKey;

  /// The key of whatever opens it.
  Key get key => Key(wordKey);

  /// What it is called, in the language in use.
  String nameIn(Words words) => words.text(wordKey);

  /// Opens it in the phone's browser.
  Future<void> open() => launchUrl(Uri.parse('$apiBaseUrl$path'), mode: LaunchMode.externalApplication);
}

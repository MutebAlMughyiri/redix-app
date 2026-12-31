// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../config/app_config.dart';
import '../users/person_rules.dart';
import 'email_code.dart';
import 'session.dart';

/// The ways into REDIX (UC-002, redix-api #230 B4): a code by email or Telegram, and a Google account. Each asks and checks here, sends through the [Session], and hands it
/// the answer to open; the session keeps the tokens.
class SignIn {
  /// The ways to open [_session], keeping Google's verifier in the phone's secure storage.
  const SignIn(this._session, [this._storage = const FlutterSecureStorage()]);

  final Session _session;
  final FlutterSecureStorage _storage;

  /// Where the phone keeps, while Google's page is open, the verifier only it holds (redix-api #188 R8).
  static const _googleVerifierKey = 'googleVerifier';

  /// Asks for a code to sign in with, sent to the email [login] is or to the email of the account whose mobile it is (redix-api #190 R1, R16), in [language],
  /// the phone's (AC-02.10); every ask sends one (the owner, 11 Dec 2026). Returns an empty string once asked, otherwise the word key of the refusal:
  /// `signIn.invalidLogin` or `signIn.noConnection`. What is neither is refused here first, as the API refuses it (redix-api #107 R2).
  Future<String> askForCode(String login, String language) async {
    if (!isLogin(login)) {
      return 'signIn.invalidLogin';
    }
    try {
      final response = await _session.requests.postSignedOut('/auth/sign-in-code', {'login': loginAsSent(login)}, language);
      await config.holdCodeLifetime();
      return response.statusCode < 300 ? '' : refusalOf(answerOf(response), 'signIn');
    } on Exception catch (error) {
      debugPrint('Code not asked: $error');
      return _session.requests.connection.whyFailed('signIn.noConnection');
    }
  }

  /// Signs in with the code the last [askForCode] for [login] sent (FR-01), as [typedCode] was typed, in [language], the one the person's notices are emailed in
  /// (redix-api #124 R13). Returns an empty string once the session is open, otherwise the word key of the refusal: `signIn.codeWrong` or `signIn.noConnection`. A
  /// code that cannot be right is refused here first, spending none of the API's tries (redix-api #107 R2).
  Future<String> withCode(String login, String install, String typedCode, String language) async {
    final code = codeAsSent(typedCode);
    if (refusalOfCode(code).isNotEmpty) {
      return refusalOfCode(code);
    }
    try {
      return await _session.openFrom(await _session.requests.postSignedOut('/auth/sign-in-code/finish', {'login': loginAsSent(login), 'install': install, 'code': code}, language));
    } on Exception catch (error) {
      debugPrint('Sign-in failed: $error');
      return _session.requests.connection.whyFailed('signIn.noConnection');
    }
  }

  /// Opens REDIX's Telegram bot in Telegram, for the first-time steps: start, then share the number (redix-api #215 R1, D13).
  Future<void> openTelegram() async {
    await launchUrl(apiUri('/auth/telegram'), mode: LaunchMode.externalApplication);
  }

  /// Opens Google's page in the phone's browser, in [language], to sign in with a Google account, the second way in (redix-api #188 R1, R3, #190 R20): the phone keeps a
  /// verifier only it holds and sends its challenge, so the code REDIX's page hands back opens nothing in another app's hands (R8).
  Future<void> beginGoogleSignIn(String language) async {
    final random = Random.secure();
    final verifier = base64Url.encode([for (var i = 0; i < 32; i++) random.nextInt(256)]).replaceAll('=', '');
    await _storage.write(key: _googleVerifierKey, value: verifier);
    final challenge = base64Url.encode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', '');
    final start = apiUri('/auth/google/start').replace(queryParameters: {'app': appLinkScheme, 'challenge': challenge, 'language': language});
    await launchUrl(start, mode: LaunchMode.externalApplication);
  }

  /// Finishes signing in with Google from [link], the app's own link REDIX's page after Google sent the phone to: the code it brought, traded on this phone's [install]
  /// with the verifier [beginGoogleSignIn] kept, which is spent either way (R8), in [language], the one the person's notices are emailed in (redix-api #124 R13). A
  /// refusal becomes the sign-in screen's notice: `signIn.googleFailed` or `signIn.noConnection`.
  Future<void> finishGoogleSignIn(Uri link, String install, String language) async {
    final verifier = await _storage.read(key: _googleVerifierKey) ?? '';
    await _storage.delete(key: _googleVerifierKey);
    final refusal = await _tradeGoogleCode(link.queryParameters['code'] ?? '', verifier, install, language);
    if (refusal.isNotEmpty) {
      _session.refuseSignIn(refusal);
    }
  }

  Future<String> _tradeGoogleCode(String code, String verifier, String install, String language) async {
    if (verifier.isEmpty || code.isEmpty) {
      return 'signIn.googleFailed';
    }
    try {
      return await _session.openFrom(await _session.requests.postSignedOut('/auth/google/finish', {'code': code, 'verifier': verifier, 'install': install}, language));
    } on Exception catch (error) {
      debugPrint('Google sign-in not finished: $error');
      return _session.requests.connection.whyFailed('signIn.noConnection');
    }
  }
}

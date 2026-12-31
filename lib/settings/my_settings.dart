// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api.dart';
import '../auth/email_code.dart';
import '../auth/session.dart';
import '../format/number_format.dart';
import '../users/person_rules.dart';

/// What the signed-in person keeps of their own, as their session last said it: their name, email and mobile, how many rows each list reads and the project sign-in
/// opens, and the way to change each, every change renewing the session so it says it (redix-api #127, #190, #235 R9, AC-37.1). All empty while nobody is signed in.
class MySettings {
  /// The settings of whoever is signed in to [_session], which carries them in its answers and sends their changes.
  MySettings(this._session);

  final Session _session;
  var _displayName = '';
  var _email = '';
  var _mobile = '';
  var _numberOfRows = 0;
  var _defaultProjectId = '';

  /// Takes what [session], an answer of the API's session routes, says of the person's own settings: empty ones once the session ends.
  void follow(Map<String, dynamic> session) {
    _displayName = session.text('displayName');
    _email = session.text('email');
    _mobile = session.text('mobile');
    _numberOfRows = session.count('numberOfRows');
    _defaultProjectId = session.text('defaultProjectId');
  }

  /// The project sign-in opens directly, skipping the list (AC-37.1); empty when none, or when they can no longer read it (AC-37.2).
  String get defaultProjectId => _defaultProjectId;

  /// Makes [projectId] the default project, which sign-in opens directly. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> setDefaultProject(String projectId) => _changeThenRenew(() => _session.requests.post('/projects/$projectId/default', {}), 'projects');

  /// Clears the default project. Returns an empty string once made, otherwise the word key of the refusal.
  Future<String> removeDefaultProject() => _changeThenRenew(() => _session.requests.delete('/projects/default'), 'projects');

  /// Sends a change the session itself says, then renews the session so it says it: an empty string once made, otherwise the word key of the refusal,
  /// starting with [wordPrefix], or its noConnection when nothing answered.
  Future<String> _changeThenRenew(Future<http.Response> Function() send, String wordPrefix) async {
    try {
      final response = await send();
      if (response.statusCode >= 300) {
        return refusalOf(answerOf(response), wordPrefix);
      }
      await _session.renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Not changed: $error');
      return _session.requests.connection.whyFailed('$wordPrefix.noConnection');
    }
  }

  /// Their name as it shows on entries, their email until they type one (redix-api #190 D12); empty when nobody is.
  String get displayName => _displayName;

  /// Their email, which Settings shows under «بريدي» (redix-api #127, AC-56.1); empty when nobody is.
  String get email => _email;

  /// Their mobile, which signs in too (redix-api #190 R16); empty when none.
  String get mobile => _mobile;

  /// How many rows each of their lists reads at a time, in the app and on the web, which Settings shows and changes (the owner, 30 Dec 2026, redix-api #235 R9); zero
  /// when nobody is signed in, when no page counts as full.
  int get numberOfRows => _numberOfRows;

  /// Keeps the user's own number of rows (redix-api #235 R9 to R11), 50 for any larger as the API keeps it, then renews the session, which says it. Returns an empty
  /// string once kept, otherwise the word key of the refusal: `users.invalidNumberOfRows` for what is no whole number above zero, refused here first as the API refuses
  /// it (redix-api #107 R2), or `users.noConnection`. It changes nothing a screen shows but how many rows, which the newest entries follow by the renewal, so
  /// [ApiRequests.changedWhile] does not count it and the home reads them once (redix-app #122 R10).
  Future<String> keepNumberOfRows(String typed) async {
    final number = int.tryParse(westernDigits(typed.trim())) ?? 0;
    if (number <= 0) {
      return 'users.invalidNumberOfRows';
    }
    return _changeThenRenew(() => _session.requests.putUncounted('/me/number-of-rows', {'numberOfRows': number}), 'users');
  }

  /// Asks for a code to [email], the new address typed in Settings › «بريدي» (redix-api #127, AC-56.1), in [language], the phone's (AC-02.10); the email stays as it was until the
  /// code is entered. Returns an empty string once sent, otherwise the word key of the refusal: `users.emailInvalid`, `users.emailTaken` or
  /// `users.noConnection`.
  /// An email that cannot be an address is refused here first (redix-api #107 R2).
  Future<String> askEmailCode(String email, String language) async {
    if (refusalOfEmail(email).isNotEmpty) {
      return 'users.${refusalOfEmail(email)}';
    }
    try {
      final response = await _session.requests.post('/me/email', {'email': email}, language: language);
      return response.statusCode < 300 ? '' : refusalOf(answerOf(response), 'users');
    } on Exception catch (error) {
      debugPrint('Email code not asked: $error');
      return _session.requests.connection.whyFailed('users.noConnection');
    }
  }

  /// Makes [email], the address the last code went to, the user's once [typedCode] is right (redix-api #127, AC-56.1), then renews the session, which says it. Returns an
  /// empty string once made, otherwise the word key of the refusal: `signIn.codeWrong`, `users.emailTaken` or `users.noConnection`, the word the first step says too.
  /// A code that cannot be right is refused here first, spending none of the API's tries; one typed in Arabic digits is sent in Western digits (redix-api #107 R2).
  Future<String> confirmEmail(String email, String typedCode) async {
    final code = codeAsSent(typedCode);
    if (refusalOfCode(code).isNotEmpty) {
      return refusalOfCode(code);
    }
    try {
      final response = await _session.requests.post('/me/email/confirm', {'email': email, 'code': code});
      if (response.statusCode >= 300) {
        return refusalOf(answerOf(response), response.statusCode == 409 ? 'users' : 'signIn');
      }
      await _session.renew();
      return '';
    } on Exception catch (error) {
      debugPrint('Email not confirmed: $error');
      return _session.requests.connection.whyFailed('users.noConnection');
    }
  }

  /// Keeps the user's own name and mobile, which Settings shows under «اسمي وجوالي» (redix-api #190 R2, D12), then renews the session, which says them; a name left empty
  /// becomes their email. Returns an empty string once kept, otherwise the word key of the refusal: `users.invalidName`, `users.invalidMobile`, `users.mobileTaken` or
  /// `users.noConnection`. What the API would refuse of its own is refused here first (redix-api #107 R2).
  Future<String> keepDetails(String displayName, String mobile) async {
    final wrong = refusalOfDetails(displayName, mobile);
    if (wrong.isNotEmpty) {
      return 'users.$wrong';
    }
    return _changeThenRenew(() => _session.requests.put('/me', {'displayName': displayName, 'mobile': westernDigits(mobile)}), 'users');
  }
}

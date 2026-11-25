// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';

/// A limit the API's checks hold to, which `GET /config` answers under its [key] (redix-api #107 R8).
enum Limit {
  /// The longest description an entry keeps (BR-11).
  entryDescription('entryDescriptionMaxLength'),

  /// The longest name anything of a project may have: an account, an item, a partner (naming.MaxLength).
  name('nameMaxLength'),

  /// The longest notes a transfer keeps (FR-23).
  transferNotes('transferNotesMaxLength');

  const Limit(this.key);

  /// The key `GET /config` answers it under.
  final String key;
}

/// The configurable values the API keeps (UC-070): how long a request waits for its answer, and how large a picture may be (redix-api #97 D2); and the fixed limits
/// its checks hold to, so a field is checked against the API's own number before it is sent (redix-api #107 R8). Read at start, before anyone signs in, and kept for
/// the next start. Until the first answer ever arrives each is zero: a request waits as long as the phone lets it, and a picture or a description is sent as it is,
/// for the API to refuse.
class AppConfig {
  static const _keptKey = 'config';

  var _requestTimeout = Duration.zero;
  var _fileTimeout = Duration.zero;
  var _pictureLimitBytes = 0;
  var _limits = const <Limit, int>{};

  /// How long any request waits for its answer before the app says there is no connection.
  Duration get requestTimeout => _requestTimeout;

  /// How long a file sent or read waits: an invoice, a document, a report's file.
  Duration get fileTimeout => _fileTimeout;

  /// The size a picture an entry keeps must stay under, in bytes, the API's pictureLimitBytes (NFR-06, redix-api #97 D2); zero until it is first read.
  int get pictureLimitBytes => _pictureLimitBytes;

  /// Whether [text] is longer than [limit] lets it be (redix-api #107 R8), counted as the API counts it: in characters, once trimmed. Never before the limit
  /// is first read.
  bool isTooLong(String text, Limit limit) {
    final most = _limits[limit] ?? 0;
    return most > 0 && text.trim().runes.length > most;
  }

  /// Takes the values kept from the last start.
  Future<void> restore() async {
    final kept = (await SharedPreferences.getInstance()).getString(_keptKey) ?? '';
    if (kept.isNotEmpty) {
      apply(jsonDecode(kept) as Map<String, dynamic>);
    }
  }

  /// Reads the values from the API and keeps them for the next start; without a network the kept ones stay.
  Future<void> refresh() async {
    try {
      final response = await timed(http.get(apiUri('/config')));
      if (response.statusCode == 200) {
        apply(jsonOf(response) as Map<String, dynamic>);
        await (await SharedPreferences.getInstance()).setString(_keptKey, utf8.decode(response.bodyBytes));
      }
    } on Exception catch (error) {
      debugPrint('Config not read: $error');
    }
  }

  /// Takes [values] as the API answers them, each by its key as text.
  @visibleForTesting
  void apply(Map<String, dynamic> values) {
    _requestTimeout = Duration(seconds: _wholeOf(values, 'requestTimeoutSeconds'));
    _fileTimeout = Duration(seconds: _wholeOf(values, 'fileTimeoutSeconds'));
    _pictureLimitBytes = _wholeOf(values, 'pictureLimitBytes');
    _limits = {for (final limit in Limit.values) limit: _wholeOf(values, limit.key)};
  }

  /// The whole number [values] holds under [key]; zero for none.
  static int _wholeOf(Map<String, dynamic> values, String key) => int.tryParse('${values[key] ?? ''}') ?? 0;
}

/// The app's one config, read at start.
final config = AppConfig();

/// The answer to [request], given up after the configured time (UC-070): a [file] sent or read waits [AppConfig.fileTimeout], any other request
/// [AppConfig.requestTimeout]. Giving up throws a [TimeoutException], an [Exception] every caller already answers as no connection.
Future<T> timed<T>(Future<T> request, {bool file = false}) {
  final limit = file ? config.fileTimeout : config.requestTimeout;
  return limit == Duration.zero ? request : request.timeout(limit);
}

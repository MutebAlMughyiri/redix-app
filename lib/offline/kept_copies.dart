// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io' show FileSystemException, HttpDate;

import 'package:flutter/foundation.dart';

import 'local_store.dart';

/// What the phone keeps of what the API answered, for when the network is gone (FR-16): which reads are kept, each kept with the moment it was
/// read, and read back; all forgotten at sign-out. The session reads through it (redix-api #148).
class KeptCopies {
  /// The copies kept in [_store], the session's own.
  const KeptCopies(this._store);

  final LocalStore _store;
  static const _copies = 'copies';

  /// Where each kept copy's moment is kept, by the same path: when the API answered it, as an HTTP date.
  static const _copyMoments = 'copyMoments';

  /// Whether a read of [path] is kept for when the network is gone: a screen's own read, its query asking nothing but how many (`take`) and the first page (`before=0`),
  /// a value left empty asking nothing. A search - a text, a kind, a status, a person, a period, a chosen thing - is not kept, so the phone keeps the size of the project, not
  /// every search it made, and a search with no network says it needs one (the owner, 24 Nov 2026, redix-api findings row 403).
  static bool keepsCopyOf(String path) => Uri.parse(path).queryParametersAll.entries.every(
    (asked) => asked.key == 'take' || asked.value.every((value) => value.isEmpty || asked.key == 'before' && value == '0'),
  );

  /// Keeps [text] as what the API [path] answers now, until sign-out: an extra, so a copy the phone cannot keep - an address too long for a
  /// file name - leaves the answer as it was read (findings row 394).
  Future<void> keepCopy(String path, String text) async {
    try {
      await _store.write(_copies, path, text);
      await _store.write(_copyMoments, path, HttpDate.format(DateTime.now()));
    } on FileSystemException catch (error) {
      debugPrint('No copy kept of $path: $error');
    }
  }

  /// What the API [path] answered when last read; empty when it was not.
  Future<String> copyOf(String path) => _store.read(_copies, path);

  /// When the kept copy of [path] was read, as an HTTP date; empty when none was kept.
  Future<String> momentOf(String path) => _store.read(_copyMoments, path);

  /// Forgets every kept copy, as signing out does.
  Future<void> clear() async {
    await _store.clear(_copies);
    await _store.clear(_copyMoments);
  }
}

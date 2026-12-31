// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import 'api_object.dart';
import '../auth/session.dart';

/// A list the API owns, as it last answered, and the way to change it.
abstract class ApiList<T> extends ApiObject<List<T>> {
  /// The list at the API [path], made from JSON by [fromJson], whose word keys start with [wordPrefix].
  ApiList(Session session, String path, String wordPrefix, T Function(Map<String, dynamic>) fromJson)
    : super(session, path, wordPrefix, (json) => [for (final item in json! as List<dynamic>) fromJson(item as Map<String, dynamic>)], <T>[]);

  /// Every item, in the order the API gives.
  List<T> get all => value;

  /// Reads it from its first page, forgetting that a page after it came back empty or could not be read.
  @override
  Future<void> load() {
    _reads++;
    _reachedEnd = false;
    _moreMessage = '';
    return super.load();
  }

  var _reads = 0;
  var _readingMore = false;
  var _moreMessage = '';
  var _reachedEnd = false;

  /// True while the last page read came full, by the list's own page size, so another may follow; never for a list the API answers whole.
  @protected
  bool get lastPageFull => false;

  /// True while another page may follow the items shown, which [more] reads as the person scrolls to the end (redix-api #235 R5), or from the home's Show more: the last page read came full, and no
  /// page read after it came back empty.
  bool get mayHaveMore => lastPageFull && !_reachedEnd;

  /// True while the page after the last item shown is being read.
  bool get isReadingMore => _readingMore;

  /// The word key saying the page after the last item shown could not be read; empty once it was, or while none was asked.
  String get moreMessage => _moreMessage;

  /// The API address of the page after the last item shown, for a list read a page at a time.
  @protected
  String get nextPath => '';

  /// Reads the page after the last item shown and adds it under them (redix-app #89, redix-api #235 R5): once, however often the person reaches the end while it is read
  /// (findings row 400), and nothing once no other may follow or while the list itself is read. A list that changed under it (409 listChanged) is read again from its
  /// first page (D6); one that could not be read keeps what showed and says why in [moreMessage]. A page that arrives once the list is read again, as a new search or
  /// number of rows makes it, is dropped, so no row shows twice (findings row 735).
  Future<void> more() async {
    if (_readingMore || isLoading || !mayHaveMore) {
      return;
    }
    final read = _reads;
    final pagePath = nextPath;
    _readingMore = true;
    _moreMessage = '';
    notifyListeners();
    try {
      final page = await readAt(pagePath);
      if (_reads == read) {
        _reachedEnd = page.isEmpty;
        show([...all, ...page]);
      }
    } on ListChanged {
      await load();
    } on Exception catch (error) {
      debugPrint('$pagePath not read: $error');
      _moreMessage = loadFailedKey;
    }
    _readingMore = false;
    notifyListeners();
  }
}

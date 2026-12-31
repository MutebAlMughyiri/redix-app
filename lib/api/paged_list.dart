// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import 'api_list.dart';
import '../auth/session.dart';
import '../ui/arabic_spelling.dart';

/// A list the API answers a page at a time (redix-api #235): its first page as a screen opens, the person's number of rows (R9), the next after the last item shown as the person
/// scrolls to its end, and what a search or a filter asks the API for, read again from the first page (D7).
abstract class PagedList<T> extends ApiList<T> {
  /// The list at the API [_listPath], each item named for the next page's `before` by [_keyOf], made from JSON by [fromJson], its word keys under [wordPrefix].
  PagedList(this._session, this._listPath, String wordPrefix, T Function(Map<String, dynamic>) fromJson, this._keyOf) : super(_session, _listPath, wordPrefix, fromJson) {
    readAgainOnNumberOfRows();
  }

  final Session _session;
  final String _listPath;
  final String Function(T item) _keyOf;
  var _asked = const <String, String>{};

  @override
  @protected
  bool get lastPageFull => all.isNotEmpty && _session.mine.numberOfRows > 0 && all.length % _session.mine.numberOfRows == 0;

  @override
  @protected
  String get nextPath => _pathOf({'before': _keyOf(all.last)});

  /// Reads the first page for a screen that is opening, asking the API besides for [asked] alone, such as the one entry a notification opens: a search or a filter
  /// does not outlive its screen.
  @override
  void loadOnOpen({Map<String, String> asked = const {}}) {
    _asked = _kept(asked);
    pointAt(_pathOf(const {}));
    super.loadOnOpen();
  }

  /// Shows only the items holding [typed], as the API reads it in Western digits, from the first page, keeping the filter.
  Future<void> search(String typed) => readWith({'text': typedForApi(typed)});

  /// Shows only the items the filter [chosen] keeps, by its name as the API reads it, from the first page, keeping what was typed.
  Future<void> filter(Enum chosen) => readWith({'filter': chosen.name});

  /// Reads the list again from its first page, asking the API besides what it asked before for [asked]: a filter, the one item a notification opens; a value left empty
  /// asks nothing.
  @protected
  Future<void> readWith(Map<String, String> asked) {
    _asked = _kept({..._asked, ...asked});
    pointAt(_pathOf(const {}));
    return load();
  }

  /// What [asked] asks of the API: a value left empty asks nothing.
  static Map<String, String> _kept(Map<String, String> asked) => {
    for (final MapEntry(:key, :value) in asked.entries)
      if (value.isNotEmpty) key: value,
  };

  /// What the list asked of the API besides its page, by name: the search typed and the filter chosen.
  @protected
  Map<String, String> get asked => _asked;

  String _pathOf(Map<String, String> page) {
    final query = {..._asked, ...page};
    return query.isEmpty ? _listPath : Uri(path: _listPath, queryParameters: query).toString();
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../config/local_config.dart';
import 'entry_row.dart';
import 'project_entries.dart';

/// The newest of a project's entries, as many at a time as this phone shows (redix-app #105): the home reads only these, never the whole list, and each next page, read as
/// the person scrolls to the end (redix-api #235 R5), is the page after the last entry shown, and no other (redix-api findings row 383). A read of the list asks for the pages shown at the count chosen now, so coming back keeps what
/// showed and a count changed in Settings applies at the next read. The one owner of reading entries a page at a time: the Entries screen's search adds its own [query]
/// (redix-app #104).
class NewestEntries extends ProjectEntries {
  /// The newest entries of the project [projectId], seen through [session], as many at a time as [_localConfig] keeps.
  NewestEntries(super.session, super.projectId, this._localConfig) : _shownWhenRead = _localConfig.entriesShown {
    _localConfig.addListener(_followCount);
  }

  final LocalConfig _localConfig;
  var _pages = 1;
  int _shownWhenRead;

  int get _asked => _pages * _localConfig.entriesShown;

  /// Shows the first page again, for the home opening, read once the frame in progress is drawn.
  void openFirstPage() {
    _pages = 1;
    loadOnOpen();
  }

  /// What the read asks of the API besides how many: nothing for the newest.
  @protected
  Map<String, Object> get query => const {};

  /// Reads the first page again: what a change of [query] does.
  @protected
  Future<void> readFirstPage() {
    _pages = 1;
    return load();
  }

  @override
  Future<void> load() {
    _pages = min(_pages, _mostPages);
    _shownWhenRead = _localConfig.entriesShown;
    pointAt(_pathOf({'take': '$_asked'}));
    return super.load();
  }

  /// Reads again once the count chosen in Shared settings is not the one the last read asked at, so it shows as soon as one comes back, read once (redix-app #122 R10,
  /// D4); only while a screen shows it, since a project opened before reads at the count chosen now when its home opens again.
  void _followCount() {
    if (hasListeners && _localConfig.entriesShown != _shownWhenRead) {
      unawaited(load());
    }
  }

  /// The most pages one read asks for: as many as the API's pageMost holds, at least one, since it answers no more, so a list read past it comes back to the most
  /// and reads on as the person scrolls (redix-api #212 R8); as many as show before pageMost is first read.
  int get _mostPages => config.pageMost == 0 ? _pages : max(1, config.pageMost ~/ _localConfig.entriesShown);

  String _pathOf(Map<String, String> page) => Uri(path: '/projects/$projectId/entries', queryParameters: {...query, ...page}).toString();

  /// The page after the last entry shown, as many as show at a time.
  @override
  @protected
  String get nextPath => _pathOf({'take': '${_localConfig.entriesShown}', 'before': all.last.id});

  /// Reads the page after the last entry shown and adds it under them, counted among the pages a read of the list asks for again once it added entries.
  @override
  Future<void> more() async {
    final shown = all.length;
    await super.more();
    if (all.length > shown) {
      _pages++;
    }
  }

  /// True while the last read filled every page asked for, so older entries may follow.
  @override
  @protected
  bool get lastPageFull => all.length >= _asked;

  /// The newest entries, as many as show at a time, whatever the next pages added: what the home-screen widget lists (redix-app #86 R9).
  List<EntryRow> get firstPage => all.take(_localConfig.entriesShown).toList();
}

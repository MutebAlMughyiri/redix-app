// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/history/login_history_kind.dart';
import 'package:redix/history/history_thing.dart';
import 'package:redix/history/history_action.dart';
import 'package:redix/history/history_area.dart';

/// The names under [prefix] the API holds words for, as tool/sync_translations.dart last wrote its database's word keys into WordKey: every name a line of
/// «سجل المشروع» or «سجلي» can send, since the web and the app say each in its words.
List<String> _namesWithWordsUnder(String prefix) => [
  for (final found in RegExp("= '${RegExp.escape(prefix)}(\\w+)';").allMatches(File('lib/words/word_getters.g.dart').readAsStringSync())) found[1]!,
];

/// Checks that the API holds words under [prefix] and that each is the name of one of [read], so a line naming it is read rather than refused whole.
void _expectEveryNameRead(String prefix, List<Enum> read) {
  final names = _namesWithWordsUnder(prefix);
  expect(names, isNotEmpty, reason: 'the words under $prefix');
  expect(names, everyElement(isIn(read.map((value) => value.name))), reason: 'the names under $prefix');
}

void main() {
  group('redix-api #86, #202: every name the API\'s two histories can send is one the app reads, so no history fails whole on a line', () {
    test('every thing a line of «سجل المشروع» can name', () => _expectEveryNameRead('history.thing.', HistoryThing.values));

    test('every action a line of «سجل المشروع» can say', () => _expectEveryNameRead('history.action.', HistoryAction.values));

    test('every kind either history is filtered under', () => _expectEveryNameRead('history.area.', HistoryArea.values));

    test('every kind a line of «سجلي» can be', () => _expectEveryNameRead('history.login.', LoginHistoryKind.values));
  });
}

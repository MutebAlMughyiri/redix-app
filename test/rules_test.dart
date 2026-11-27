// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A business rule's number as the BRS writes it and as a test's name may: BR-13, AC-46.2, AC_46_2. This file is no test of any rule, so the
/// gate leaves it out.
final _rule = RegExp(r'(?:^|[^A-Za-z])(BR|FR|NFR|AC)[-_]?(\d+)(?:[._](\d+))?');

/// Every rule [text] names, each written as the BRS writes it, two digits before its point: BR-07, AC-46.2.
Iterable<String> _rulesIn(String text) =>
    _rule.allMatches(text).map((found) => '${found[1]}-${found[2]!.padLeft(2, '0')}${found[3] == null ? '' : '.${found[3]}'}');

void main() {
  test('redix-api #95 R1 to R5, R7: every rule a use case page\'s table names is named by a test of the app, a widget or a Patrol test; a row '
      'that says retired, and a page that opens **Retired, name what no longer holds', () {
    final named = {
      for (final folder in ['test', 'patrol_test'])
        for (final file in Directory(folder).listSync(recursive: true).whereType<File>())
          if (file.path.endsWith('_test.dart') && !file.path.endsWith('rules_test.dart')) ..._rulesIn(file.readAsStringSync()),
    };
    final pages = Directory('docs/use-cases').listSync().whereType<File>().where((file) => file.path.endsWith('.md')).toList();
    expect(pages, isNotEmpty);
    final unnamed = <String>[];
    for (final page in pages) {
      final text = page.readAsStringSync();
      if (text.split('\n## ').first.contains('**Retired')) continue;
      final rules = {
        for (final line in text.split('\n'))
          if (line.startsWith('|') && !line.toLowerCase().contains('retired')) ..._rulesIn(line),
      }.where((rule) => !named.contains(rule));
      if (rules.isNotEmpty) unnamed.add('${page.uri.pathSegments.last} names ${rules.join(', ')}, which no test names');
    }
    expect(unnamed, isEmpty);
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// One owner of every gap (redix-api #230, the review of 31 Dec 2026), as `AppColor` owns every color.
void main() {
  test('redix-api #230: every gap between two things is an AppGap; no file types a gap as a number', () {
    final typesAGap = RegExp(r'SizedBox\((height|width): *[0-9]');
    final strays = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart'))
          for (final (number, line) in file.readAsLinesSync().indexed)
            if (typesAGap.hasMatch(line)) '${file.path}:${number + 1}',
    ];

    expect(strays, isEmpty);
  });
}

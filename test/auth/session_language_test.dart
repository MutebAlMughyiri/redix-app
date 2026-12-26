// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../app_harness.dart';

void main() {
  testWidgets('redix-api findings row 660: an English phone asks the API in English, so a built-in item comes named Capital', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession});

    expect(api.sentLanguages, contains(('/projects', 'en')));
  });

  testWidgets('redix-api findings row 660: an Arabic phone asks the API in Arabic, never in English', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession}, locale: const Locale('ar'));

    expect(api.sentLanguages, contains(('/projects', 'ar')));
    expect(api.sentLanguages.where((sent) => sent.$2 == 'en'), isEmpty);
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';

import 'app_harness.dart';

/// Runs around every test file: before each test the config holds the lists GET /config answers, as the API keeps them (findings rows 645, 646), and
/// a test then applies its own values, which replace them, before it starts the app.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() => config.apply({'everyMember': everyMember.join(','), 'quickRejectionReasons': quickRejectionReasons.join(',')}));
  await testMain();
}

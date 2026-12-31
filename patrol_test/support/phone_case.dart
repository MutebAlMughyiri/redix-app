// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'made_up_invoice.dart';
import 'pc.dart';
import 'phone_screens.dart';
import 'report.dart';

/// One test case on the phone.
class _PhoneCase {
  const _PhoneCase(this.name, this.body, {required this.skip});

  final String name;
  final Future<void> Function(PatrolIntegrationTester $) body;
  final bool skip;
}

var _cases = <_PhoneCase>[];

/// The longest one case may run, so a case that hangs fails as broken with its steps so far, and the cases after it still run (redix-api findings row 739). Without it
/// a hung case held its job until CI's 75-minute step limit, which named no case. On CI on 31 Dec 2026 the longest case alone in its class took 71 s, and the
/// longest class, 29 cases, 375 s.
const _caseLimit = Duration(minutes: 5);

/// One business use case: its cases run one after another in the one open app, each signing out with the real button before the next signs in (the owner, 9 Nov 2026: "dont close and kill app every time").
/// Each case leaves its record on the PC, its steps, its data and a picture of the screen as it ended, pass or fail (redix-api #216), and a failed one its reason too; the
/// next case still runs, as it does after a case that outlives [_caseLimit]. The app on screen is resumed, and the test binding is told so: it starts each
/// class with no lifecycle state, and until one arrives Flutter never tells Android it can go back, so on Android 16 a back press closes the app instead of the screen.
void phoneClass(String name, void Function() register) {
  final cases = _cases = <_PhoneCase>[];
  register();
  patrolTest(
    name,
    timeout: const Timeout(Duration(hours: 1)),
    config: const PatrolTesterConfig(existsTimeout: Duration(seconds: 30), visibleTimeout: Duration(seconds: 30)),
    ($) async {
      WidgetsApp.debugAllowBannerOverride = false;
      $.tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final failed = <String>[];
      for (final phoneCase in cases) {
        CaseRecord.current = CaseRecord(phoneCase.name, name);
        if (phoneCase.skip) {
          await Pc.note('SKIP ${phoneCase.name}');
          await Pc.keepCase(CaseRecord.current.result('skipped', ''));
          continue;
        }
        CameraWithAPicture.reset();
        final clock = Stopwatch()..start();
        try {
          await Pc.restoreNetwork().then((_) => phoneCase.body($)).timeout(_caseLimit);
          final thrown = $.tester.takeException();
          if (thrown != null) {
            throw StateError('$thrown');
          }
          await Pc.note('PASS ${clock.elapsed.inSeconds}s ${phoneCase.name}');
          await Pc.keepCase(CaseRecord.current.result('passed', ''));
        } catch (error) {
          failed.add(phoneCase.name);
          await Pc.restoreNetwork();
          await Pc.note('FAIL ${clock.elapsed.inSeconds}s ${phoneCase.name}: $error');
          await Pc.keepCase(CaseRecord.current.result(error is TestFailure ? 'failed' : 'broken', '$error'));
          await $.backToTheApp();
        }
      }
      CaseRecord.current = CaseRecord.none;
      expect(failed, isEmpty, reason: '${failed.length} of ${cases.length} cases failed');
    },
  );
}

/// Adds a case to the class being declared.
void phoneCase(String name, Future<void> Function(PatrolIntegrationTester $) body, {bool skip = false}) => _cases.add(_PhoneCase(name, body, skip: skip));

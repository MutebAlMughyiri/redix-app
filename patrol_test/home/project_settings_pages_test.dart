// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/reports/summary.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_info_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('Project settings, four to a page, swiped round (the owner, 11 Nov 2026)', () {
    phoneCase('the card opens on the four used most; a swipe shows the next four; after the last page comes the first again', ($) async {
      final manager = await Given.manager();
      final id = manager.projectId;
      await $.onTheHome(manager);
      await $.reach($(HomeScreen.contractsKey(id)));
      for (final key in [HomeScreen.reportsKey(id), HomeScreen.itemReportsKey(id, SummarySide.expenses), HomeScreen.itemReportsKey(id, SummarySide.revenue)]) {
        expect($(key), findsOneWidget);
      }
      expect($(HomeScreen.suppliersKey(id)), findsNothing);
      expect($(HomeScreen.accountsKey(id)), findsNothing);
      expect($(HomeScreen.settingsDotKey(id, 3)), findsOneWidget);

      await $.swipeProjectSettings();
      for (final item in [await Given.itemNamed(manager, 'رأس المال'), await Given.itemNamed(manager, 'توزيعات الأرباح'), await Given.itemNamed(manager, 'المبيعات')]) {
        expect($(HomeScreen.builtInKey(id, item)), findsOneWidget, reason: 'redix-api #226 A2, #229 D5: the three built-in items open the second page');
      }
      expect($(HomeScreen.suppliersKey(id)), findsOneWidget);
      expect($(HomeScreen.accountsKey(id)), findsNothing);
      await $.swipeProjectSettings();
      expect($(HomeScreen.accountsKey(id)), findsOneWidget);
      expect($.tester.widget<TextButton>(find.byKey(HomeScreen.vatKey(id))).onPressed, isNull, reason: 'the owner, 12 Nov 2026: grayed until the next release');
      expect($.tester.widget<Tooltip>(find.ancestor(of: find.byKey(HomeScreen.vatKey(id)), matching: find.byType(Tooltip)).first).message, $.words.commonNextRelease, reason: 'findings row 536: a parked button says why it is gray');
      expect($(HomeScreen.contractsKey(id)), findsNothing);

      for (var page = 3; page <= $.projectSettingPageCount; page++) {
        await $.swipeProjectSettings();
      }
      expect($(HomeScreen.contractsKey(id)), findsOneWidget);
    });

    phoneCase('a button on another page opens its screen once swiped to', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.projectInfoKey(manager.projectId));
      await $.reach($(ProjectInfoScreen.nameKey));
    });
  });
}

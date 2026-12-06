// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/ui/picker_field.dart';
import 'package:redix/words/language_switch.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// A new manager standing on the project's Columns.
Future<Person> onColumns(PatrolIntegrationTester $) async {
  final manager = await Given.manager(project: 'مشروع B');
  await $.fromTheHome(manager, HomeScreen.columnsKey(manager.projectId));
  await $.reach($(keyedBy(ColumnsScreen.nameKey)));
  return manager;
}

void main() {
  phoneClass('Columns (UC-013, redix-api #196)', () {
    phoneCase('R7: the five fixed columns are marked fixed', ($) async {
      final manager = await onColumns($);
      for (final name in ['التاريخ', 'الوصف', 'نوع الحركة', 'الحساب', 'المبلغ']) {
        final id = (await Given.columnNamed(manager, name))['id'] as String;
        await $.goTo($(ColumnsScreen.nameKey(id)));
        await $.says(ColumnsScreen.fixedKey(id), $.words.columnsFixed);
      }
    });

    phoneCase('redix-app #126 R1, R2: Columns change nothing: no New column, no handle, no swipe', ($) async {
      await onColumns($);
      expectNothingToChange();
      await $.picture('columns');
    });

    phoneCase('in Arabic a field on the entry forms carries its column\'s name', ($) async {
      final manager = await Given.manager();
      final table = await Given.firstPurchaseTable(manager);
      await $.onTheList(manager);
      await $(ProjectsScreen.sharedSettingsKey).tap();
      await $.goTo($(LanguageSwitch.arabicKey));
      await $(LanguageSwitch.arabicKey).tap();
      await $.until(() => Directionality.of($.tester.element(find.byKey(SharedSettingsScreen.languageKey))) == TextDirection.rtl);
      await $.tapOn(SharedSettingsScreen.switchProjectKey);
      await $.openProject(manager.projectId);
      await $.tapOn(HomeScreen.addEntryKey(manager.projectId));
      await $.pickTable(table.tableId);
      await $.goTo($(AddEntryScreen.dateKey));
      expect($.tester.widget<PickerField>(find.byKey(AddEntryScreen.dateKey)).label, 'التاريخ *');
    });
  });
}

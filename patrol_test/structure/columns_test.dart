// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/column_dialog.dart';
import 'package:redix/structure/columns_screen.dart';
import 'package:redix/structure/project_column.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';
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
  await $.reach($(ColumnsScreen.addKey));
  return manager;
}

/// Adds a column named [name] holding [holds], with the choices [choices] for a list, and answers its id.
Future<String> addColumn(PatrolIntegrationTester $, Person manager, String name, ColumnHolds holds, {List<String> choices = const []}) async {
  await $.tapOn(ColumnsScreen.addKey);
  await $(ColumnDialog.nameKey).enterText(name);
  await $.tapOn(ColumnDialog.holdsKey);
  await $.tester.tap(find.byKey(ColumnDialog.holdsOptionKey(holds)).hitTestable());
  await $.pumpAndSettle();
  for (final (at, choice) in choices.indexed) {
    if (at > 0) await $.tapOn(ColumnDialog.addChoiceKey);
    await $.fill(ColumnDialog.choiceNameKey(at), choice);
  }
  await $.tapOn(ChangeDialog.saveKey);
  await $.gone($(ColumnDialog.nameKey));
  return $.idOf('columns.name.', () async => (await Given.columnNamed(manager, name))['id'] as String);
}

/// The line under the column [id].
String detailsOf(PatrolIntegrationTester $, String id) => $.tester.widget<Text>(find.byKey(ColumnsScreen.detailsKey(id))).data!;

void main() {
  phoneClass('Columns (UC-013, redix-api #196)', () {
    phoneCase('R2: a column is added with its name and what it holds, last in the project', ($) async {
      final manager = await onColumns($);
      final id = await addColumn($, manager, 'المساحة م²', ColumnHolds.number);
      expect((await Given.columns(manager)).last['id'], id);
      await $.picture('columns');
    });

    phoneCase('D4: a list column is added with its choices, in their order', ($) async {
      final manager = await onColumns($);
      await addColumn($, manager, 'الدور', ColumnHolds.list, choices: ['أرضي', 'أول']);
      final column = await Given.columnNamed(manager, 'الدور');
      expect([for (final choice in column['choices'] as List<dynamic>) (choice as Map<String, dynamic>)['name']], ['أرضي', 'أول']);
    });

    phoneCase('D6, G2: a tap opens a column on its name, saying what it holds, and the name is saved', ($) async {
      final manager = await onColumns($);
      final id = await addColumn($, manager, 'رقم الأمر', ColumnHolds.text);
      await $.tapOn(ColumnsScreen.rowKey(id).body);
      await $.reach($(ColumnDialog.nameKey));
      expect($.typed(ColumnDialog.nameKey), 'رقم الأمر');
      await $.picture('column');
      await $(ColumnDialog.nameKey).enterText('رقم أمر الشراء');
      await $.tapOn(ChangeDialog.saveKey);
      await $.gone($(ColumnDialog.nameKey));
      await $.says(ColumnsScreen.nameKey(id), 'رقم أمر الشراء');
    });

    phoneCase('R7: the five fixed columns are marked fixed and do not swipe', ($) async {
      final manager = await onColumns($);
      for (final name in ['التاريخ', 'الوصف', 'نوع الحركة', 'الحساب', 'المبلغ']) {
        final id = (await Given.columnNamed(manager, name))['id'] as String;
        await $.goTo($(ColumnsScreen.nameKey(id)));
        await $.says(ColumnsScreen.fixedKey(id), $.words.columnsFixed);
        expect($(ColumnsScreen.rowKey(id).swipe), findsNothing);
      }
    });

    phoneCase('G3: a swipe removes a column from the project once confirmed in its row; a short one removes nothing', ($) async {
      final manager = await onColumns($);
      final id = await addColumn($, manager, 'رقم الأمر', ColumnHolds.text);
      await $.swipeToAsk(ColumnsScreen.rowKey(id), share: 0.15);
      await Future<void>.delayed(const Duration(seconds: 1));
      await $.pumpAndSettle();
      expect($(ColumnsScreen.nameKey(id)), findsOneWidget);
      await $.swipeAway(ColumnsScreen.rowKey(id));
      await $.gone($(ColumnsScreen.nameKey(id)));
      expect((await Given.columns(manager)).map((column) => column['id']), isNot(contains(id)));
    });

    phoneCase('D3: dragging a column sends the new order', ($) async {
      final manager = await onColumns($);
      final first = await addColumn($, manager, 'العمود الأول', ColumnHolds.text);
      final second = await addColumn($, manager, 'العمود الثاني', ColumnHolds.text);
      await $.goTo($(ColumnsScreen.nameKey(second)));
      expect($.topOf(ColumnsScreen.nameKey(first)), lessThan($.topOf(ColumnsScreen.nameKey(second))));
      await $.dragDown(ColumnsScreen.handleKey(first), distance: 2 * ($.topOf(ColumnsScreen.rowKey(second)) - $.topOf(ColumnsScreen.rowKey(first))) + 20);
      await $.until(() => $.topOf(ColumnsScreen.nameKey(first)) > $.topOf(ColumnsScreen.nameKey(second)));
      final ids = [for (final column in await Given.columns(manager)) column['id']];
      expect(ids.indexOf(first), greaterThan(ids.indexOf(second)));
    });

    phoneCase('a refused column stays in its dialog, with why', ($) async {
      await onColumns($);
      await $.tapOn(ColumnsScreen.addKey);
      await $(ColumnDialog.nameKey).enterText(' ');
      await $.tapOn(ChangeDialog.saveKey);
      await $.says(ChangeDialog.messageKey, $.words.columnsInvalidName);
      expect($(ColumnDialog.nameKey), findsOneWidget);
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

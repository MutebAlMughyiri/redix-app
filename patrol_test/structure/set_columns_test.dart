// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/item_tables_screen.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/set_columns_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/picker_field.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/words/language_switch.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/project_tables.dart';
import '../support/steps.dart';

/// A new manager with a new column set, standing on its columns.
Future<({Person manager, String set, String setName})> onColumns(PatrolIntegrationTester $) async {
  final manager = await Given.manager(project: 'مشروع B');
  final setName = 'Set ${Given.unique()}';
  final set = await Given.columnSet(manager, setName);
  await openColumns($, manager, set);
  return (manager: manager, set: set, setName: setName);
}

/// [manager] goes from the home to the columns of the set [set].
Future<void> openColumns(PatrolIntegrationTester $, Person manager, String set) async {
  await $.fromTheHome(manager, HomeScreen.columnSetsKey(manager.projectId));
  await $.tapOn(NamedListScreen.rowKey('columnSets', set).body);
  await $.reach($(SetColumnsScreen.hintKey));
}

/// Adds the column [name] holding [holds], a kind of value or a list's id, and saves.
Future<void> addColumn(PatrolIntegrationTester $, String name, {String holds = 'text'}) async {
  await $.tapOn(SetColumnsScreen.addKey);
  await $(SetColumnsScreen.columnNameKey).enterText(name);
  await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  await $.pumpAndSettle();
  await $(SetColumnsScreen.holdsKey).tap();
  await $.pumpAndSettle();
  await $.tester.tap(find.byKey(SetColumnsScreen.holdsOptionKey(holds).label).hitTestable());
  await $.pumpAndSettle();
  await $(ChangeDialog.saveKey).tap();
}

/// The line under the column [id].
String detailsOf(PatrolIntegrationTester $, String id) => $.tester.widget<Text>(find.byKey(SetColumnsScreen.detailsKey(id))).data!;

void main() {
  phoneClass('A set\'s columns (UC-013, redix-api #193)', () {
    phoneCase('AC-41.1: a required column is added to the set', ($) async {
      final made = await onColumns($);
      await $.tapOn(SetColumnsScreen.addKey);
      await $(SetColumnsScreen.columnNameKey).enterText('المساحة م²');
      await $(SetColumnsScreen.requiredKey).tap();
      await $(ChangeDialog.saveKey).tap();
      final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'المساحة م²'));
      await $.goTo($(SetColumnsScreen.nameKey(id)));
      expect(detailsOf($, id), contains($.words.columnsRequired));
      await $.picture('set-columns');
    });

    phoneCase('R3, R14: a column offers one of the project\'s lists, and says which', ($) async {
      final manager = await Given.manager();
      final list = await Given.list(manager, 'الجهة', choices: ['شرق', 'غرب']);
      final set = await Given.columnSet(manager, 'Set ${Given.unique()}');
      await openColumns($, manager, set);
      await addColumn($, 'جهة التسليم', holds: list);
      final id = await $.idOf('columns.name.', () => Given.columnNamed(manager, set, 'جهة التسليم'));
      expect(detailsOf($, id), contains('${$.words.columnsTypeList}: الجهة'));
      await $.menuChoice(SetColumnsScreen.menuKey(id), SetColumnsScreen.editKey);
      await $.saysContaining(SetColumnsScreen.choicesKey, 'شرق');
      await $.saysContaining(SetColumnsScreen.choicesKey, 'غرب');
    });

    phoneCase('R3: a column offers the project\'s suppliers, accounts and payment methods', ($) async {
      final made = await onColumns($);
      for (final (name, holds, word) in [
        ('المورد', 'supplier', $.words.columnsTypeSupplier),
        ('الحساب', 'account', $.words.columnsTypeAccount),
        ('طريقة الدفع', 'paymentMethod', $.words.columnsTypePaymentMethod),
      ]) {
        await addColumn($, name, holds: holds);
        final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, name));
        await $.goTo($(SetColumnsScreen.nameKey(id)));
        expect(detailsOf($, id), contains(word));
      }
    });

    phoneCase('redix-api #102, #119: a swipe deletes a column once confirmed in its row', ($) async {
      final made = await onColumns($);
      await addColumn($, 'رقم الأمر');
      final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'رقم الأمر'));
      await $.swipeAway(SetColumnsScreen.rowKey(id));
      expect($(ConfirmDialog.dialogKey), findsNothing);
      await $.gone($(SetColumnsScreen.nameKey(id)));
    });

    phoneCase('it opens on this set, by its name', ($) async {
      final made = await onColumns($);
      await $.says(ScreenTitle.subjectKey, made.setName);
    });

    phoneCase('R7: the date and the amount are fixed: no delete, no swipe, and only their names change', ($) async {
      final made = await onColumns($);
      for (final name in ['التاريخ', 'المبلغ']) {
        final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, name));
        await $.says(SetColumnsScreen.chipKey(id), $.words.columnsFixed);
        expect($(SetColumnsScreen.rowKey(id).swipe), findsNothing);
        expect($(SetColumnsScreen.rowKey(id).bar), findsNothing);
        await $.menuChoice(SetColumnsScreen.menuKey(id), SetColumnsScreen.editKey);
        await $.reach($(SetColumnsScreen.fixedColumnKey));
        expect($.tester.widget<SwitchListTile>(find.byKey(SetColumnsScreen.requiredKey)).onChanged, isNull);
        await $(ChangeDialog.cancelKey).tap();
        await $.gone($(SetColumnsScreen.columnNameKey));
      }
    });

    phoneCase('R7: a column every project once had, the account, is deleted as any other', ($) async {
      final manager = await Given.manager();
      final set = await Given.setNamed(manager, revenueSet);
      await openColumns($, manager, set);
      final id = await $.idOf('columns.name.', () => Given.columnNamed(manager, set, 'الحساب'));
      await $.goTo($(SetColumnsScreen.nameKey(id)));
      await $.swipeAway(SetColumnsScreen.rowKey(id));
      await $.gone($(SetColumnsScreen.nameKey(id)));
    });

    phoneCase('dragging sends the new order', ($) async {
      final made = await onColumns($);
      await addColumn($, 'العمود الأول');
      final first = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'العمود الأول'));
      await addColumn($, 'العمود الثاني');
      final second = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'العمود الثاني'));
      await $.goTo($(SetColumnsScreen.nameKey(second)));
      expect($.topOf(SetColumnsScreen.nameKey(first)), lessThan($.topOf(SetColumnsScreen.nameKey(second))));
      await $.dragDown(SetColumnsScreen.handleKey(first), distance: 100);
      await $.until(() => $.topOf(SetColumnsScreen.nameKey(first)) > $.topOf(SetColumnsScreen.nameKey(second)));
      expect($.topOf(SetColumnsScreen.nameKey(first)), greaterThan($.topOf(SetColumnsScreen.nameKey(second))));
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
      expect($.tester.widget<PickerField>(find.byKey(AddEntryScreen.dateKey)).label, 'التاريخ');
    });

    phoneCase('redix-api #102: a short swipe deletes nothing', ($) async {
      final made = await onColumns($);
      await addColumn($, 'رقم الأمر');
      final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'رقم الأمر'));
      await $.swipeToAsk(SetColumnsScreen.rowKey(id), share: 0.15);
      await Future<void>.delayed(const Duration(seconds: 1));
      await $.pumpAndSettle();
      expect($(SetColumnsScreen.nameKey(id)), findsOneWidget);
    });

    phoneCase('AC-41.3: no dialog offers to change what a column holds', ($) async {
      final made = await onColumns($);
      await addColumn($, 'رقم الأمر');
      final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'رقم الأمر'));
      await $.menuChoice(SetColumnsScreen.menuKey(id), SetColumnsScreen.editKey);
      await $.reach($(SetColumnsScreen.requiredKey));
      expect($(SetColumnsScreen.holdsKey), findsNothing);
    });

    phoneCase('R8: the date and the amount are not offered, and what the set holds once already is gray', ($) async {
      final manager = await Given.manager();
      final set = await Given.setNamed(manager, revenueSet);
      await openColumns($, manager, set);
      await $.tapOn(SetColumnsScreen.addKey);
      await $(SetColumnsScreen.holdsKey).tap();
      await $.pumpAndSettle();
      bool isOffered(String value) => $.tester.widgetList<DropdownMenuItem<String>>(find.byKey(SetColumnsScreen.holdsOptionKey(value), skipOffstage: false)).first.enabled;
      expect((isOffered('account'), isOffered('file'), isOffered('supplier'), isOffered('text')), (false, false, true, true));
      for (final never in ['entryDate', 'entryAmount']) {
        expect(find.byKey(SetColumnsScreen.holdsOptionKey(never), skipOffstage: false), findsNothing);
      }
    });

    phoneCase('a refused column stays in its dialog, with why', ($) async {
      await onColumns($);
      await addColumn($, ' ');
      await $.says(ChangeDialog.messageKey, $.words.columnsInvalidName);
      expect($(SetColumnsScreen.columnNameKey), findsOneWidget);
    });

    phoneCase('R16: a column\'s change reaches every table pointing at its set, and a table\'s own copy of the set keeps its columns to itself', ($) async {
      final manager = await Given.manager();
      final category = await Given.category(manager, 'Category ${Given.unique()}');
      final itemName = 'Item ${Given.unique()}';
      final item = await Given.item(manager, category, itemName);
      final other = await Given.item(manager, category, 'Item ${Given.unique()}');
      await $.fromTheHome(manager, HomeScreen.categoriesKey(manager.projectId));
      await $.tapOn(CategoriesScreen.categoryTileKey(category));
      await $.goTo($(CategoriesScreen.itemNameKey(item)));
      await $.menuChoice(CategoriesScreen.itemMenuKey(item), CategoriesScreen.tablesKey);
      await $.menuChoice(ItemTablesScreen.menuKey(await Given.tableNamed(manager, item, itemName)), ItemTablesScreen.ownColumnsKey);
      await Future<void>.delayed(const Duration(seconds: 2));
      await $.pumpAndSettle();
      await Given.column(manager, item, 'رقم الأمر');
      expect((await Given.columns(manager, item)).map((column) => column['name']), contains('رقم الأمر'));
      expect((await Given.columns(manager, other)).map((column) => column['name']), isNot(contains('رقم الأمر')));
    });
  });
}

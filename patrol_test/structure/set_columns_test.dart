// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/structure/item_tables_screen.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/new_list_dialog.dart';
import 'package:redix/structure/set_columns_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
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

/// Adds a column of text named [name], and answers its id.
Future<String> addText(PatrolIntegrationTester $, ({Person manager, String set, String setName}) made, String name) async {
  await $.tapOn(SetColumnsScreen.addKey('text'));
  await $.saveName(name);
  await $.gone($(OneFieldDialog.fieldKey));
  return $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, name));
}

/// Taps what adds [value], whose column is then named [name], and answers the column's id.
Future<String> addPart(PatrolIntegrationTester $, Person manager, String set, String value, String name) async {
  await $.tapOn(SetColumnsScreen.addKey(value));
  return $.idOf('columns.name.', () => Given.columnNamed(manager, set, name));
}

/// Whether [value] may still be added.
bool isOffered(PatrolIntegrationTester $, String value) => $.tester.widget<ActionChip>(find.byKey(SetColumnsScreen.addKey(value))).onPressed != null;

/// The line under the column [id].
String detailsOf(PatrolIntegrationTester $, String id) => $.tester.widget<Text>(find.byKey(SetColumnsScreen.detailsKey(id))).data!;

void main() {
  phoneClass('A set\'s columns (UC-013, redix-api #193)', () {
    phoneCase('AC-41.1, R52, R56: a value is added by its name alone, then made required by one tap', ($) async {
      final made = await onColumns($);
      final id = await addText($, made, 'المساحة م²');
      await $.tapOn(SetColumnsScreen.requiredKey(id));
      await $.until(() => $.tester.widget<FilterChip>(find.byKey(SetColumnsScreen.requiredKey(id))).selected);
      expect((await Given.columnsOfSet(made.manager, made.set)).singleWhere((column) => column['id'] == id)['isRequired'], isTrue);
      await $.picture('set-columns');
    });

    phoneCase('R51: one tap adds each part of the entry with its name ready, and it turns gray', ($) async {
      final made = await onColumns($);
      for (final (part, name, word) in [
        ('description', $.words.columnsTypeDescription, $.words.columnsTypeDescription),
        ('supplier', $.words.columnsNameSupplier, $.words.columnsTypeSupplier),
        ('paymentMethod', $.words.columnsNamePaymentMethod, $.words.columnsTypePaymentMethod),
        ('file', $.words.columnsNameFile, $.words.columnsTypeFile),
        ('agreement', $.words.columnsTypeAgreement, $.words.columnsTypeAgreement),
      ]) {
        final id = await addPart($, made.manager, made.set, part, name);
        await $.goTo($(SetColumnsScreen.nameKey(id)));
        expect(detailsOf($, id), word);
        await $.goTo($(SetColumnsScreen.addKey(part)));
        await $.until(() => !isOffered($, part));
      }
    });

    phoneCase('R53: a list of the project is added by one tap, and says which', ($) async {
      final manager = await Given.manager();
      final list = await Given.list(manager, 'الجهة', choices: ['شرق', 'غرب']);
      final set = await Given.columnSet(manager, 'Set ${Given.unique()}');
      await openColumns($, manager, set);
      final id = await addPart($, manager, set, list, 'الجهة');
      await $.goTo($(SetColumnsScreen.nameKey(id)));
      expect(detailsOf($, id), '${$.words.columnsTypeList}: الجهة');
    });

    phoneCase('R53: a new list is made with its choices on the page, and its column with it', ($) async {
      final made = await onColumns($);
      await $.tapOn(SetColumnsScreen.addKey('list'));
      await $(NewListDialog.choiceKey(0)).enterText('أرضي');
      await $(NewListDialog.choiceKey(1)).enterText('أول');
      await $.saveName('الدور');
      await $.gone($(OneFieldDialog.fieldKey));
      final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, 'الدور'));
      await $.goTo($(SetColumnsScreen.nameKey(id)));
      expect(detailsOf($, id), '${$.words.columnsTypeList}: الدور');
      final list = await Given.listNamed(made.manager, 'الدور');
      await Given.choiceNamed(made.manager, list, 'أرضي');
      await Given.choiceNamed(made.manager, list, 'أول');
    });

    phoneCase('R55: the page shows the table as a report prints it, money added and money taken out', ($) async {
      final made = await onColumns($);
      final movement = await Given.columnNamed(made.manager, made.set, 'نوع الحركة');
      final amount = await Given.columnNamed(made.manager, made.set, 'المبلغ');
      await $.goTo($(SetColumnsScreen.printedCellKey(MovementType.minus, amount)));
      await $.says(SetColumnsScreen.printedCellKey(MovementType.plus, movement), $.words.movementPlus);
      await $.says(SetColumnsScreen.printedCellKey(MovementType.minus, amount), '(100.00)');
    });

    phoneCase('redix-api #102, #119: a swipe deletes a column once confirmed in its row', ($) async {
      final made = await onColumns($);
      final id = await addText($, made, 'رقم الأمر');
      await $.swipeAway(SetColumnsScreen.rowKey(id));
      expect($(ConfirmDialog.dialogKey), findsNothing);
      await $.gone($(SetColumnsScreen.nameKey(id)));
    });

    phoneCase('it opens on this set, by its name', ($) async {
      final made = await onColumns($);
      await $.says(ScreenTitle.subjectKey, made.setName);
    });

    phoneCase('R7, R47, R60: the date, the movement type, the account and the amount are fixed: no swipe and no switch, and their names change', ($) async {
      final made = await onColumns($);
      for (final name in ['التاريخ', 'نوع الحركة', 'الحساب', 'المبلغ']) {
        final id = await $.idOf('columns.name.', () => Given.columnNamed(made.manager, made.set, name));
        await $.says(SetColumnsScreen.chipKey(id), $.words.columnsFixed);
        for (final none in [SetColumnsScreen.rowKey(id).swipe, SetColumnsScreen.rowKey(id).bar, SetColumnsScreen.requiredKey(id)]) {
          expect($(none), findsNothing);
        }
        await $.tapOn(SetColumnsScreen.rowKey(id).body);
        await $.saveName('$name ٢');
        await $.gone($(OneFieldDialog.fieldKey));
        await $.says(SetColumnsScreen.nameKey(id), '$name ٢');
      }
    });

    phoneCase('dragging sends the new order', ($) async {
      final made = await onColumns($);
      final first = await addText($, made, 'العمود الأول');
      final second = await addText($, made, 'العمود الثاني');
      await $.goUpTo($(SetColumnsScreen.nameKey(first)));
      await $.goTo($(SetColumnsScreen.nameKey(first)));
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
      expect($.tester.widget<PickerField>(find.byKey(AddEntryScreen.dateKey)).label, 'التاريخ *');
    });

    phoneCase('redix-api #102: a short swipe deletes nothing', ($) async {
      final made = await onColumns($);
      final id = await addText($, made, 'رقم الأمر');
      await $.swipeToAsk(SetColumnsScreen.rowKey(id), share: 0.15);
      await Future<void>.delayed(const Duration(seconds: 1));
      await $.pumpAndSettle();
      expect($(SetColumnsScreen.nameKey(id)), findsOneWidget);
    });

    phoneCase('AC-41.3: a tap on a column asks its name alone', ($) async {
      final made = await onColumns($);
      final id = await addText($, made, 'رقم الأمر');
      await $.tapOn(SetColumnsScreen.rowKey(id).body);
      await $.reach($(OneFieldDialog.fieldKey));
      expect($.typed(OneFieldDialog.fieldKey), 'رقم الأمر');
      expect($(TextField), findsOneWidget);
    });

    phoneCase('R8: no fixed column is offered, and what the set holds once already is gray', ($) async {
      final manager = await Given.manager();
      final set = await Given.setNamed(manager, revenueSet);
      await openColumns($, manager, set);
      await $.goTo($(SetColumnsScreen.addKey('agreement')));
      expect([for (final part in ['description', 'file', 'supplier', 'text']) isOffered($, part)], [false, false, true, true]);
      for (final never in ['entryDate', 'movement', 'account', 'entryAmount']) {
        expect($(SetColumnsScreen.addKey(never)), findsNothing);
      }
    });

    phoneCase('a refused column stays in its dialog, with why', ($) async {
      await onColumns($);
      await $.tapOn(SetColumnsScreen.addKey('text'));
      await $.saveName(' ');
      await $.says(ChangeDialog.messageKey, $.words.columnsInvalidName);
      expect($(OneFieldDialog.fieldKey), findsOneWidget);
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

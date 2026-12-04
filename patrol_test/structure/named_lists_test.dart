// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/list_choices_screen.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/new_list_dialog.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/project_tables.dart';
import '../support/steps.dart';

/// A new manager with a new list, standing on its choices.
Future<({Person manager, String list, String listName})> onChoices(PatrolIntegrationTester $, {List<String> choices = const []}) async {
  final manager = await Given.manager();
  final listName = 'List ${Given.unique()}';
  final list = await Given.list(manager, listName, choices: choices);
  await $.fromTheHome(manager, HomeScreen.listsKey(manager.projectId));
  await $.tapOn(NamedListScreen.rowKey('lists', list).body);
  await $.reach($(ListChoicesScreen.addKey));
  return (manager: manager, list: list, listName: listName);
}

void main() {
  phoneClass('Column sets and lists (UC-013, redix-api #193)', () {
    phoneCase('R1: a column set is added, renamed and, pointed at by nothing, deleted', ($) async {
      final manager = await Given.manager();
      await $.fromTheHome(manager, HomeScreen.columnSetsKey(manager.projectId));
      await $.tapOn(NamedListScreen.addKey('columnSets'));
      await $.saveName('أعمدة الموقع');
      final id = await $.idOf('columnSets.row.', () => Given.setNamed(manager, 'أعمدة الموقع'));
      await $.picture('column-sets');
      await $.menuChoice(NamedListScreen.menuKey('columnSets', id), NamedListScreen.renameKey('columnSets'));
      await $.reach($(OneFieldDialog.fieldKey));
      expect($.typed(OneFieldDialog.fieldKey), 'أعمدة الموقع');
      await $.saveName('أعمدة الموقع كلها');
      await $.gone($(OneFieldDialog.fieldKey));
      await $.says(NamedListScreen.rowKey('columnSets', id).title, 'أعمدة الموقع كلها');
      await $.swipeAway(NamedListScreen.rowKey('columnSets', id));
      await $.gone($(NamedListScreen.rowKey('columnSets', id).title));
    });

    phoneCase('a set a table points at is not deleted, and the bar says so', ($) async {
      final manager = await Given.manager();
      final set = await Given.setNamed(manager, purchasesSet);
      await $.fromTheHome(manager, HomeScreen.columnSetsKey(manager.projectId));
      await $.swipeAway(NamedListScreen.rowKey('columnSets', set));
      await $.messageShows('columnSets.setInUse');
      await $.goTo($(NamedListScreen.rowKey('columnSets', set).title));
    });

    phoneCase('R53: a list is added with its choices, and opens on them', ($) async {
      final manager = await Given.manager();
      await $.fromTheHome(manager, HomeScreen.listsKey(manager.projectId));
      await $.tapOn(NamedListScreen.addKey('lists'));
      await $(NewListDialog.choiceKey(0)).enterText('شرق');
      await $.saveName('الجهة');
      final id = await $.idOf('lists.row.', () => Given.listNamed(manager, 'الجهة'));
      await $.says(NamedListScreen.rowKey('lists', id).subtitle, 'شرق');
      await $.tapOn(NamedListScreen.rowKey('lists', id).body);
      await $.says(ScreenTitle.subjectKey, 'الجهة');
      await $.reach($(ListChoicesScreen.rowKey(await Given.choiceNamed(manager, id, 'شرق')).title));
    });

    phoneCase('a list added with no choice opens on none', ($) async {
      final manager = await Given.manager();
      await $.fromTheHome(manager, HomeScreen.listsKey(manager.projectId));
      await $.tapOn(NamedListScreen.addKey('lists'));
      await $.saveName('الجهة');
      final id = await $.idOf('lists.row.', () => Given.listNamed(manager, 'الجهة'));
      await $.tapOn(NamedListScreen.rowKey('lists', id).body);
      await $.reach($(ListChoicesScreen.emptyKey));
    });

    phoneCase('R5, R49: a choice is added by its name alone', ($) async {
      final made = await onChoices($);
      await $.tapOn(ListChoicesScreen.addKey);
      await $.saveName('سحب');
      final id = await $.idOf('choices.row.', () => Given.choiceNamed(made.manager, made.list, 'سحب'));
      await $.says(ListChoicesScreen.rowKey(id).title, 'سحب');
      await $.picture('list-choices');
    });

    phoneCase('R5: a choice stops being offered and is offered again', ($) async {
      final made = await onChoices($, choices: ['شرق']);
      final id = await $.idOf('choices.row.', () => Given.choiceNamed(made.manager, made.list, 'شرق'));
      await $.menuChoice(ListChoicesScreen.menuKey(id), ListChoicesScreen.stopKey);
      await $.says(ListChoicesScreen.rowKey(id).subtitle, $.words.listsStopped);
      await $.menuChoice(ListChoicesScreen.menuKey(id), ListChoicesScreen.offerKey);
      await $.gone($(ListChoicesScreen.rowKey(id).subtitle));
    });

    phoneCase('dragging a choice sends the new order', ($) async {
      final made = await onChoices($, choices: ['شرق', 'غرب']);
      final first = await $.idOf('choices.row.', () => Given.choiceNamed(made.manager, made.list, 'شرق'));
      final second = await Given.choiceNamed(made.manager, made.list, 'غرب');
      await $.dragDown(ListChoicesScreen.handleKey(first), distance: 100);
      await $.until(() => $.topOf(ListChoicesScreen.rowKey(first).title) > $.topOf(ListChoicesScreen.rowKey(second).title));
      expect($.topOf(ListChoicesScreen.rowKey(first).title), greaterThan($.topOf(ListChoicesScreen.rowKey(second).title)));
    });

    phoneCase('a refused choice stays in its dialog, with why', ($) async {
      await onChoices($, choices: ['شرق']);
      await $.tapOn(ListChoicesScreen.addKey);
      await $(OneFieldDialog.fieldKey).enterText('شرق');
      await $(ChangeDialog.saveKey).tap();
      await $.reach($(ChangeDialog.messageKey));
      expect($(OneFieldDialog.fieldKey), findsOneWidget);
    });
  });
}

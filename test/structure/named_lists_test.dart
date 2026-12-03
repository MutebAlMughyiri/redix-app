// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/columns.dart';
import 'package:redix/structure/list_choices_screen.dart';
import 'package:redix/structure/named_list_screen.dart';
import 'package:redix/structure/project_list.dart';
import 'package:redix/structure/set_columns_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';

import '../app_harness.dart';

/// redix-api #193: a project's column sets (R9, R10) and its lists (R14–R16).
void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<void> save(WidgetTester tester, FakeApi api, String name) => act(tester, api, () async {
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), name);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  Future<FakeApi> openSetting(WidgetTester tester, Key Function(String projectId) button, void Function(FakeApi api) given, {String status = 'active', List<String> permissions = managerAndFinance}) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions);
    given(api);
    await openProject(tester, api);
    await scrollAndTap(tester, api, button('project-0'));
    return api;
  }

  /// The two kinds of rows this screen shows: what their words start with, their button, the way the API adds one, and the code it refuses one in use with.
  final kinds = [
    (
      kind: 'columnSets',
      path: 'column-sets',
      button: HomeScreen.columnSetsKey,
      add: (FakeApi api, String name) => api.addColumnSet('project-0', name)['id']! as String,
      of: (FakeApi api) => api.columnSets['project-0']!,
      inUse: 'setInUse',
      taken: 'setNameTaken',
    ),
    (
      kind: 'lists',
      path: 'lists',
      button: HomeScreen.listsKey,
      add: (FakeApi api, String name) => api.addList('project-0', name)['id']! as String,
      of: (FakeApi api) => api.lists['project-0']!,
      inUse: 'listInUse',
      taken: 'listNameTaken',
    ),
  ];

  for (final (:kind, :path, :button, :add, :of, :inUse, :taken) in kinds) {
    group(kind, () {
      testWidgets('it shows every one of the project under its title', (tester) async {
        late String first;
        await openSetting(tester, button, (api) => first = add(api, 'الأولى'));

        expect((text(tester, ScreenTitle.titleKey), text(tester, ScreenTitle.subjectKey)), ('en $kind.title', 'مشروع A'));
        expect(text(tester, NamedListScreen.rowKey(kind, first).title), 'الأولى');
      });

      testWidgets('a new one joins the list', (tester) async {
        final api = await openSetting(tester, button, (_) {});

        await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.addKey(kind))));
        await save(tester, api, 'الثانية');

        expect(api.sentStructureChanges.single.$1, '/projects/project-0/$path');
        expect(api.sentStructureChanges.single.$2, {'name': 'الثانية'});
        expect(text(tester, NamedListScreen.rowKey(kind, of(api).single['id']! as String).title), 'الثانية');
      });

      testWidgets("a name the naming rule refuses stays in the dialog with the API's word, and nothing is sent", (tester) async {
        final api = await openSetting(tester, button, (_) {});

        await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.addKey(kind))));
        await save(tester, api, ' ');

        expect(text(tester, ChangeDialog.messageKey), 'en $kind.invalidName');
        expect(api.sentStructureChanges, isEmpty);
      });

      testWidgets('a name taken already stays in its dialog with why', (tester) async {
        final api = await openSetting(tester, button, (api) => add(api, 'الأولى'));
        api.structureAnswer = (status: 409, code: taken);

        await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.addKey(kind))));
        await save(tester, api, 'الأولى');

        expect(text(tester, ChangeDialog.messageKey), 'en $kind.$taken');
      });

      testWidgets('one is renamed from its menu, starting from its name', (tester) async {
        late String id;
        final api = await openSetting(tester, button, (api) => id = add(api, 'الأولى'));

        await chooseFromMenu(tester, api, NamedListScreen.menuKey(kind, id), NamedListScreen.renameKey(kind));
        expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'الأولى');
        await save(tester, api, 'باسم آخر');

        expect(api.sentStructureChanges.single.$1, 'PUT /projects/project-0/$path/$id');
        expect(text(tester, NamedListScreen.rowKey(kind, id).title), 'باسم آخر');
      });

      testWidgets('one nothing uses is deleted by a swipe', (tester) async {
        late String id;
        final api = await openSetting(tester, button, (api) => id = add(api, 'الأولى'));

        await swipeToRemove(tester, api, NamedListScreen.rowKey(kind, id));

        expect(api.sentStructureChanges.single.$1, 'DELETE /projects/project-0/$path/$id');
        expect(find.byKey(NamedListScreen.rowKey(kind, id).title), findsNothing);
      });

      testWidgets('one in use stays, and the refusal says why', (tester) async {
        late String id;
        final api = await openSetting(tester, button, (api) => id = add(api, 'الأولى'));
        api.structureAnswer = (status: 409, code: inUse);

        await swipeToRemove(tester, api, NamedListScreen.rowKey(kind, id));

        expect(text(tester, messageKeyOf('$kind.$inUse').label), 'en $kind.$inUse');
        expect(find.byKey(NamedListScreen.rowKey(kind, id).title), findsOneWidget);
      });

      testWidgets('a project with none says so', (tester) async {
        await openSetting(tester, button, (_) {});

        expect(text(tester, ApiListBody.emptyKey), 'en columns.empty');
      });

      testWidgets('a finished project shows them with nothing to change', (tester) async {
        late String id;
        await openSetting(tester, button, (api) => id = add(api, 'الأولى'), status: 'finished');

        expect(text(tester, NamedListScreen.rowKey(kind, id).title), 'الأولى');
        expect(isEnabled(tester, NamedListScreen.addKey(kind)), isFalse);
        expect(find.byKey(NamedListScreen.menuKey(kind, id)), findsNothing);
        expect(find.byKey(NamedListScreen.rowKey(kind, id).bar), findsNothing);
      });

      testWidgets('without the permission to change the structure there is no way in', (tester) async {
        final api = FakeApi()..addProject('مشروع A', permissions: ['readProject']);
        await openProject(tester, api);

        await showProjectSetting(tester, button('project-0'));

        expect(find.byKey(button('project-0')), findsNothing);
      });
    });
  }

  testWidgets('redix-api #193 R9: a set says how many columns it has and how many tables use it, read again on coming back from its columns', (tester) async {
    late Map<String, Object> set;
    final api = await openSetting(tester, HomeScreen.columnSetsKey, (api) => set = api.addColumnSet('project-0', 'أعمدة المشتريات', columns: 7, tables: 12));
    final row = NamedListScreen.rowKey('columnSets', set['id']! as String);
    expect(text(tester, row.subtitle), 'en columnSets.counts 7 12');

    await act(tester, api, () => tester.tap(find.byKey(row.body)));
    expect(find.byKey(SetColumnsScreen.nameKey(api.columns[Columns.pathOf('project-0', set['id']! as String)]!.first['id']! as String)), findsOneWidget);
    set['columns'] = 8;
    await act(tester, api, () => tester.pageBack());

    expect(text(tester, row.subtitle), 'en columnSets.counts 8 12');
  });

  testWidgets('redix-api #193 R14: a list says its choices', (tester) async {
    late String id;
    await openSetting(tester, HomeScreen.listsKey, (api) => id = api.addList('project-0', 'الجهة', choices: [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-west', 'غرب')])['id']! as String);

    expect(text(tester, NamedListScreen.rowKey('lists', id).subtitle), 'شرق · غرب');
  });

  group('the choices of a list', () {
    /// The list نوع القيد of a project, شراء and مرتجع its choices, opened as far as them.
    Future<({FakeApi api, String path, String list})> openChoices(WidgetTester tester, {String status = 'active'}) async {
      late String list;
      final api = await openSetting(
        tester,
        HomeScreen.listsKey,
        (api) => list = api.addList('project-0', 'نوع القيد', choices: [FakeApi.choice('choice-buy', 'شراء', sign: 'plus'), FakeApi.choice('choice-back', 'مرتجع', sign: 'minus')])['id']! as String,
        status: status,
      );
      await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.rowKey('lists', list).body)));
      return (api: api, path: '/projects/project-0/lists/$list/choices', list: list);
    }

    String idNamed(FakeApi api, String name) => (api.lists['project-0']!.single['choices']! as List<Map<String, Object>>).singleWhere((choice) => choice['name'] == name)['id']! as String;

    testWidgets('each shows its name and the sign it gives the amount, under the list\'s name', (tester) async {
      await openChoices(tester);

      expect((text(tester, ScreenTitle.titleKey), text(tester, ScreenTitle.subjectKey)), ('en lists.title', 'نوع القيد'));
      expect((text(tester, ListChoicesScreen.rowKey('choice-buy').title), text(tester, ListChoicesScreen.rowKey('choice-buy').subtitle)), ('شراء', 'en lists.plus'));
      expect(text(tester, ListChoicesScreen.rowKey('choice-back').subtitle), 'en lists.minus');
    });

    testWidgets('R16: a new one gives no sign unless one is chosen', (tester) async {
      final opened = await openChoices(tester);

      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.addKey)));
      await save(tester, opened.api, 'تسوية');
      expect(opened.api.sentStructureChanges.single.$1, opened.path);
      expect(opened.api.sentStructureChanges.single.$2, {'name': 'تسوية', 'sign': 'none'});
      expect(text(tester, ListChoicesScreen.rowKey(idNamed(opened.api, 'تسوية')).title), 'تسوية');

      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.addKey)));
      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.signKey(ChoiceSign.minus))));
      await save(tester, opened.api, 'خصم');
      expect(opened.api.sentStructureChanges.last.$2, {'name': 'خصم', 'sign': 'minus'});
    });

    testWidgets("a name the naming rule refuses stays in the dialog with the API's word, new or changed, and nothing is sent", (tester) async {
      final opened = await openChoices(tester);

      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.addKey)));
      await save(tester, opened.api, ' ');
      expect(text(tester, ChangeDialog.messageKey), 'en lists.invalidName');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey)));

      await chooseFromMenu(tester, opened.api, ListChoicesScreen.menuKey('choice-buy'), ListChoicesScreen.editKey);
      await save(tester, opened.api, ' ');
      expect(text(tester, ChangeDialog.messageKey), 'en lists.invalidName');
      expect(opened.api.sentStructureChanges, isEmpty);
    });

    testWidgets('one changes its name and its sign, from what it has', (tester) async {
      final opened = await openChoices(tester);

      await chooseFromMenu(tester, opened.api, ListChoicesScreen.menuKey('choice-buy'), ListChoicesScreen.editKey);
      expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'شراء');
      expect(RadioGroup.maybeOf<ChoiceSign>(tester.element(find.byKey(ListChoicesScreen.signKey(ChoiceSign.plus))))!.groupValue, ChoiceSign.plus);
      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.signKey(ChoiceSign.none))));
      await save(tester, opened.api, 'مشتريات');

      expect(opened.api.sentStructureChanges.single.$1, 'PUT ${opened.path}/choice-buy');
      expect(opened.api.sentStructureChanges.single.$2, {'name': 'مشتريات', 'sign': 'none', 'isOffered': true});
      expect((text(tester, ListChoicesScreen.rowKey('choice-buy').title), text(tester, ListChoicesScreen.rowKey('choice-buy').subtitle)), ('مشتريات', 'en lists.none'));
    });

    testWidgets('D4: one is stopped, says so, and is offered again', (tester) async {
      final opened = await openChoices(tester);

      await chooseFromMenu(tester, opened.api, ListChoicesScreen.menuKey('choice-back'), ListChoicesScreen.stopKey);
      expect(opened.api.sentStructureChanges.single.$2, {'name': 'مرتجع', 'sign': 'minus', 'isOffered': false});
      expect(text(tester, ListChoicesScreen.rowKey('choice-back').subtitle), 'en lists.stopped · en lists.minus');

      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.menuKey('choice-back'))));
      expect(find.byKey(ListChoicesScreen.stopKey), findsNothing);
      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.offerKey)));
      expect(opened.api.sentStructureChanges.last.$2['isOffered'], isTrue);
      expect(text(tester, ListChoicesScreen.rowKey('choice-back').subtitle), 'en lists.minus');
    });

    testWidgets('G4: a sign refused because a set would have two lists with signs names the set', (tester) async {
      final opened = await openChoices(tester);
      opened.api
        ..structureAnswer = (status: 409, code: 'signedListExists')
        ..structureAnswerExtra = {'set': 'أعمدة المشتريات'};

      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.addKey)));
      await act(tester, opened.api, () => tester.tap(find.byKey(ListChoicesScreen.signKey(ChoiceSign.plus))));
      await save(tester, opened.api, 'تسوية');

      expect(text(tester, ChangeDialog.messageKey), 'en lists.signedListExists أعمدة المشتريات');
    });

    testWidgets('dragging one sends the new order and it stays', (tester) async {
      final opened = await openChoices(tester);

      await act(tester, opened.api, () async {
        final gesture = await tester.startGesture(tester.getCenter(find.byKey(ListChoicesScreen.handleKey('choice-buy'))));
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.moveBy(const Offset(0, 300));
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.up();
      });

      expect(opened.api.sentStructureChanges.single.$1, '${opened.path}/reorder');
      expect(opened.api.sentStructureChanges.single.$2, {'ids': ['choice-back', 'choice-buy']});
      expect(tester.getTopLeft(find.byKey(ListChoicesScreen.rowKey('choice-back'))).dy, lessThan(tester.getTopLeft(find.byKey(ListChoicesScreen.rowKey('choice-buy'))).dy));
    });

    testWidgets('a list with no choice says so', (tester) async {
      late String list;
      final api = await openSetting(tester, HomeScreen.listsKey, (api) => list = api.addList('project-0', 'الجهة')['id']! as String);

      await act(tester, api, () => tester.tap(find.byKey(NamedListScreen.rowKey('lists', list).body)));

      expect(text(tester, ListChoicesScreen.emptyKey), 'en columns.empty');
    });

    testWidgets('a finished project shows them with nothing to change', (tester) async {
      await openChoices(tester, status: 'finished');

      expect(text(tester, ListChoicesScreen.rowKey('choice-buy').title), 'شراء');
      expect(isEnabled(tester, ListChoicesScreen.addKey), isFalse);
      expect(find.byKey(ListChoicesScreen.menuKey('choice-buy')), findsNothing);
      expect(find.byKey(ListChoicesScreen.handleKey('choice-buy')), findsNothing);
    });
  });
}

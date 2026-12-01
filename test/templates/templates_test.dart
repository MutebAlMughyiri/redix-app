// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/templates/templates_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  /// A project and one template of the user's own, opened as far as Templates, from Shared settings.
  Future<({FakeApi api, String mine})> openTemplates(WidgetTester tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    final mine = api.addTemplate('قالب الفلل', categories: 7, items: 22)['id']! as String;
    await openProject(tester, api);
    await openSettings(tester, api);
    await scrollAndTap(tester, api, SharedSettingsScreen.templatesKey);
    return (api: api, mine: mine);
  }

  Future<void> saveName(WidgetTester tester, FakeApi api, String name) => act(tester, api, () async {
    await tester.enterText(find.byKey(OneFieldDialog.fieldKey), name);
    await tester.tap(find.byKey(ChangeDialog.saveKey));
  });

  group('redix-api #111: templates', () {
    testWidgets('R2, R8: the default comes first, for everyone, then the user\'s own, each with its counts; only the user\'s own has a menu and swipes', (tester) async {
      final opened = await openTemplates(tester);

      expect(find.byType(TemplatesScreen), findsOneWidget);
      expect(text(tester, TemplatesScreen.nameKey('template-default')), 'en templates.default');
      expect(text(tester, TemplatesScreen.countsKey('template-default')), 'en templates.counts 8 26');
      expect(text(tester, TemplatesScreen.nameKey(opened.mine)), 'قالب الفلل');
      expect(text(tester, TemplatesScreen.countsKey(opened.mine)), 'en templates.counts 7 22');
      expect(tester.getTopLeft(find.byKey(TemplatesScreen.nameKey('template-default'))).dy, lessThan(tester.getTopLeft(find.byKey(TemplatesScreen.nameKey(opened.mine))).dy));
      expect(find.byKey(TemplatesScreen.menuKey('template-default')), findsNothing);
      expect(find.byKey(TemplatesScreen.rowKey('template-default').swipe), findsNothing);
      expect(find.byKey(TemplatesScreen.menuKey(opened.mine)), findsOneWidget);
      expect(find.byKey(TemplatesScreen.rowKey(opened.mine).swipe), findsOneWidget);
    });

    testWidgets('R5: a new template is made from the default by its name, and a name the rule refuses is refused before it is sent', (tester) async {
      final opened = await openTemplates(tester);

      await act(tester, opened.api, () => tester.tap(find.byKey(TemplatesScreen.addKey)));
      await saveName(tester, opened.api, ' ');
      expect(opened.api.sentTemplateChanges, isEmpty);
      expect(find.text('en templates.invalidName'), findsOneWidget);

      await saveName(tester, opened.api, 'قالب العمائر');
      expect(opened.api.sentTemplateChanges.single.$1, '/templates');
      expect(opened.api.sentTemplateChanges.single.$2, {'name': 'قالب العمائر'});
      expect(find.text('قالب العمائر'), findsOneWidget);
    });

    testWidgets('R5, G6: its menu renames it, and a name another of the user\'s templates has is refused in the API\'s word', (tester) async {
      final opened = await openTemplates(tester);

      await act(tester, opened.api, () => tester.tap(find.byKey(TemplatesScreen.menuKey(opened.mine))));
      await act(tester, opened.api, () => tester.tap(find.byKey(TemplatesScreen.renameKey)));
      expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'قالب الفلل');
      opened.api.templateAnswer = (status: 409, code: 'templateNameTaken');
      await saveName(tester, opened.api, 'قالب A');
      expect(find.text('en templates.templateNameTaken'), findsOneWidget);

      opened.api.templateAnswer = (status: 200, code: '');
      await saveName(tester, opened.api, 'قالب الفلل الجديد');
      expect(opened.api.sentTemplateChanges.last.$1, 'PUT /templates/${opened.mine}');
      expect(opened.api.sentTemplateChanges.last.$2, {'name': 'قالب الفلل الجديد'});
      expect(text(tester, TemplatesScreen.nameKey(opened.mine)), 'قالب الفلل الجديد');
    });

    testWidgets('R5, D5: a swipe asks in the template\'s own words; one a waiting project starts from is refused and stays, and once free it goes', (tester) async {
      final opened = await openTemplates(tester);
      final row = TemplatesScreen.rowKey(opened.mine);

      await swipeToAsk(tester, opened.api, row);
      expect(text(tester, row.question.label), 'en templates.deleteQuestion قالب الفلل');
      opened.api.templateAnswer = (status: 409, code: 'templateInUse');
      await act(tester, opened.api, () => tester.tap(find.byKey(row.confirm)));
      expect(find.text('en templates.templateInUse'), findsOneWidget);
      expect(find.byKey(TemplatesScreen.nameKey(opened.mine)), findsOneWidget);

      opened.api.templateAnswer = (status: 200, code: '');
      await swipeToRemove(tester, opened.api, row);
      expect(opened.api.sentTemplateChanges.last.$1, 'DELETE /templates/${opened.mine}');
      expect(find.byKey(TemplatesScreen.nameKey(opened.mine)), findsNothing);
    });

    testWidgets('D2: a tap opens the template on the structure\'s screens, its own and shaped by its maker', (tester) async {
      final opened = await openTemplates(tester);
      opened.api.addCategory(opened.mine, 'أعمال الحفر');

      await act(tester, opened.api, () => tester.tap(find.byKey(TemplatesScreen.rowKey(opened.mine))));

      expect(find.byType(CategoriesScreen), findsOneWidget);
      expect(opened.api.sentReads, contains('/projects/${opened.mine}/categories'));
      expect(find.text('أعمال الحفر'), findsOneWidget);
    });

    testWidgets('Q2, R10: Project info saves the project as a template under its name, saying what a template keeps, for whoever shapes the structure', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
      await openProject(tester, api);
      await openProjectInfo(tester, api);

      await act(tester, api, () => tester.tap(find.byKey(ProjectInfoScreen.nameMenuKey)));
      await act(tester, api, () => tester.tap(find.byKey(ProjectInfoScreen.saveAsTemplateKey)));
      expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).controller!.text, 'مشروع A');
      expect(text(tester, ProjectInfoScreen.saveAsTemplateHintKey), 'en templates.saveAsHint');
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(api.sentTemplateChanges.single.$1, '/projects/project-0/save-as-template');
      expect(api.sentTemplateChanges.single.$2, {'name': 'مشروع A'});
      expect(find.text('en templates.saved مشروع A'), findsOneWidget);
    });

    testWidgets('Q2: whoever does not shape the structure has no Save as template', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: const ['readProject', 'manageProject']);
      await openProject(tester, api);
      await openProjectInfo(tester, api);

      await act(tester, api, () => tester.tap(find.byKey(ProjectInfoScreen.nameMenuKey)));
      expect(find.byKey(ProjectInfoScreen.saveAsTemplateKey), findsNothing);
    });
  });
}

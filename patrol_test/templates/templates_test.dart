// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/structure/categories_screen.dart';
import 'package:redix/templates/templates_screen.dart';
import 'package:redix/ui/one_field_dialog.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// Signs [person] in and opens Settings > Templates from the project list.
Future<void> onTemplates(PatrolIntegrationTester $, Person person) async {
  await $.onTheList(person);
  await $(ProjectsScreen.sharedSettingsKey).tap();
  await $.tapOn(SharedSettingsScreen.templatesKey);
  await $.reach($(TemplatesScreen.addKey));
}

/// The id of the template [person] named [name].
Future<String> templateNamed(Person person, String name) async => (await Given.templates(person)).firstWhere((template) => template['name'] == name)['id'] as String;

void main() {
  phoneClass('Templates (UC-074, redix-api #111)', () {
    phoneCase('R2, R8: the default comes first, then the user\'s own with its counts, and only the user\'s own has a menu', ($) async {
      final manager = await Given.manager();
      final own = await Given.template(manager, 'قالب الفلل');
      final defaultId = (await Given.templates(manager)).first['id'] as String;
      await onTemplates($, manager);
      await $.reach($(TemplatesScreen.nameKey(own)));
      await $.says(TemplatesScreen.nameKey(own), 'قالب الفلل');
      expect($.topOf(TemplatesScreen.rowKey(defaultId)), lessThan($.topOf(TemplatesScreen.rowKey(own))));
      await $(TemplatesScreen.countsKey(own)).waitUntilExists();
      expect($(TemplatesScreen.menuKey(defaultId)), findsNothing);
      await $(TemplatesScreen.menuKey(own)).waitUntilExists();
      await $.picture('templates');
    });

    phoneCase('R5: a new template is made from the default by its name', ($) async {
      final manager = await Given.manager();
      await onTemplates($, manager);
      await $.tapOn(TemplatesScreen.addKey);
      await $.saveName('قالب العمائر');
      await $.idOf('templates.name.', () => templateNamed(manager, 'قالب العمائر'));
    });

    phoneCase('R5, G6: its menu renames it, starting from its name', ($) async {
      final manager = await Given.manager();
      final id = await Given.template(manager, 'قالب قديم');
      await onTemplates($, manager);
      await $.menuChoice(TemplatesScreen.menuKey(id), TemplatesScreen.renameKey);
      await $.reach($(OneFieldDialog.fieldKey));
      expect($.typed(OneFieldDialog.fieldKey), 'قالب قديم');
      await $.saveName('قالب جديد');
      await $.says(TemplatesScreen.nameKey(id), 'قالب جديد');
    });

    phoneCase('R5: a swipe asks in the row and removes the template', ($) async {
      final manager = await Given.manager();
      final id = await Given.template(manager, 'قالب للحذف');
      await onTemplates($, manager);
      await $.swipeAway(TemplatesScreen.rowKey(id));
      await $.gone($(TemplatesScreen.nameKey(id)));
    });

    phoneCase('D2: a tap opens the template on the structure, shaped by its maker', ($) async {
      final manager = await Given.manager();
      final id = await Given.template(manager, 'قالب للتشكيل');
      await onTemplates($, manager);
      await $.tapOn(TemplatesScreen.nameKey(id));
      await $.reach($(CategoriesScreen.addCategoryKey));
    });

    phoneCase('Q2, R10: More info saves the project as a template, saying what a template keeps', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.menuChoice(ProjectInfoScreen.nameMenuKey, ProjectInfoScreen.saveAsTemplateKey);
      await $(ProjectInfoScreen.saveAsTemplateHintKey).waitUntilExists();
      await $.saveName('قالب من المشروع');
      await $.messageShows('templates.saved');
      expect((await Given.templates(manager)).map((template) => template['name']), contains('قالب من المشروع'));
    });
  });
}

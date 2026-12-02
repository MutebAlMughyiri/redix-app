// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/partners/partners_screen.dart';
import 'package:redix/projects/new_project_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// Signs a new manager in and opens the form, answering the manager.
Future<Person> onTheForm(PatrolIntegrationTester $) async {
  final manager = await Given.manager();
  await $.onTheList(manager);
  await $.tapOn(ProjectsScreen.newProjectKey);
  await $.reach($(NewProjectScreen.nameKey));
  return manager;
}

/// Sends the form, returning once the API has answered.
Future<void> send(PatrolIntegrationTester $) async {
  await $.tapOn(NewProjectScreen.submitKey);
  await $.answered(NewProjectScreen.submitKey);
}

void main() {
  phoneClass('Start a project while signed in (UC-006, UC-066)', () {
    phoneCase('Register new project is offered to everyone signed in', ($) async {
      final member = await Given.member(await Given.manager());
      await $.onTheList(member);
      await $.reach($(ProjectsScreen.newProjectKey));
    });

    phoneCase('a signed-in person starts a project, with its units, under their own login', ($) async {
      final person = await onTheForm($);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الغربية');
      await $.tapOn(NewProjectScreen.addUnitKey);
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(person, project));
      await $.says(ProjectsScreen.detailsKey(id), 'الفلة الغربية');
      await $.says(ProjectsScreen.statusKey(id).label, $.words.projectsPending);
    });

    phoneCase('AC-05.2: a new project copies the structure of an approved earlier one', ($) async {
      final manager = await Given.manager();
      final category = 'Category ${Given.unique()}';
      await Given.category(manager, category);
      await $.onTheList(manager);
      await $.tapOn(ProjectsScreen.newProjectKey);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      await $.tapOn(NewProjectScreen.structureSourceKey);
      await $.tapOn(NewProjectScreen.structureSourceOptionKey(manager.projectId).label);
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(manager, project));
      await Given.approved(id);
      await $.restartApp();
      await $.openProject(id);
      await $.tapOn(HomeScreen.categoriesKey(id));
      await $.idOf('categories.name.', () => Given.idNamed(manager, '/projects/$id/categories', category));
    });

    phoneCase('NFR-04: the start date is today until changed, and shows as dd.MM.yyyy', ($) async {
      await onTheForm($);
      final today = DateTime.now();
      await $.says(NewProjectScreen.startDateKey.label, formatDate(today));
      final day = today.day == 1 ? 2 : 1;
      await $.tapOn(NewProjectScreen.startDateKey);
      await $.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      await $.tester.tap(find.descendant(of: picker, matching: find.text('$day')));
      await $.pumpAndSettle();
      await $.tester.tap(find.descendant(of: picker, matching: find.text(MaterialLocalizations.of($.tester.element(picker)).okButtonLabel)));
      await $.pumpAndSettle();
      await $.says(NewProjectScreen.startDateKey.label, formatDate(DateTime(today.year, today.month, day)));
    });

    phoneCase('Add unit waits for a name', ($) async {
      await onTheForm($);
      await $.goTo($(NewProjectScreen.addUnitKey));
      expect($.isEnabled(NewProjectScreen.addUnitKey), isFalse);
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الغربية');
      await $.pumpAndSettle();
      expect($.isEnabled(NewProjectScreen.addUnitKey), isTrue);
    });

    phoneCase('a refused name shows its own line, and nothing typed is lost', ($) async {
      await onTheForm($);
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الغربية');
      await send($);
      await $.says(NewProjectScreen.messageKey, $.words.projectsInvalidName);
      expect($.typed(NewProjectScreen.unitNameKey), 'الفلة الغربية');
    });

    phoneCase('BR-37: a repeated unit name is refused on this form too', ($) async {
      await onTheForm($);
      await $.fill(NewProjectScreen.nameKey, 'Project ${Given.unique()}');
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الشرقية');
      await $.tapOn(NewProjectScreen.addUnitKey);
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الشرقية');
      await send($);
      await $.says(NewProjectScreen.messageKey, $.words.projectsUnitNameTaken);
      await $.reach($(NewProjectScreen.unitKey(0)));
    });

    phoneCase('R5: a project with no description and no units is accepted', ($) async {
      final person = await onTheForm($);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(person, project));
      await $.says(ProjectsScreen.detailsKey(id), $.words.projectsNoUnits);
    });

    phoneCase('a project sent with its description, units and the last unit still typed waits for approval', ($) async {
      final person = await onTheForm($);
      await $.fill(NewProjectScreen.nameKey, 'مشروع B');
      await $.fill(NewProjectScreen.descriptionKey, 'ثلاث فلل في حي الياسمين.');
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الشرقية');
      await $.tapOn(NewProjectScreen.addUnitKey);
      await $.fill(NewProjectScreen.unitNameKey, 'الفلة الشمالية');
      await $.picture('register-project');
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(person, 'مشروع B'));
      await $.saysContaining(ProjectsScreen.detailsKey(id), 'الفلة الشمالية');
      await $.says(ProjectsScreen.statusKey(id).label, $.words.projectsPending);
    });

    phoneCase('redix-api #109: partners declared in the form, the last one still typed, go with the project', ($) async {
      final person = await onTheForm($);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      await $.fill(NewProjectScreen.partnerNameKey, 'A');
      await $.tapOn(NewProjectScreen.addPartnerKey);
      await $.fill(NewProjectScreen.partnerNameKey, 'B');
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(person, project));
      await Given.approved(id);
      final starter = Person(id: person.id, email: person.email, displayName: person.displayName, projectId: id, projectName: project);
      await $.restartApp();
      await $.openProject(id);
      await $.tapOn(HomeScreen.partnersKey(id));
      await $.idOf('partners.name.', () => Given.partnerNamed(starter, 'A'));
      await $.idOf('partners.name.', () => Given.partnerNamed(starter, 'B'));
      expect($(PartnersScreen.addKey), findsOneWidget);
    });

    phoneCase('redix-api #102: a unit is swiped off the list before sending', ($) async {
      final person = await onTheForm($);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      for (final unit in ['الفلة الشرقية', 'الفلة الشمالية']) {
        await $.fill(NewProjectScreen.unitNameKey, unit);
        await $.tapOn(NewProjectScreen.addUnitKey);
      }
      await $.swipeAway(NewProjectScreen.unitKey(0));
      await $.gone($(NewProjectScreen.unitKey(0)));
      await send($);
      final id = await $.idOf('projects.card.', () => Given.projectNamed(person, project));
      await $.says(ProjectsScreen.detailsKey(id), 'الفلة الشمالية');
    });

    phoneCase('a waiting project offers its manager nothing: no star, no opening', ($) async {
      final manager = await Given.registered(project: 'مشروع B', manager: 'ريم');
      await $.onTheList(manager);
      await $.reach($(ProjectsScreen.statusKey(manager.projectId)));
      expect($(ProjectsScreen.starKey(manager.projectId)), findsNothing);
      await $.picture('project-waiting');
      await $(ProjectsScreen.cardKey(manager.projectId)).tap();
      await $.pumpAndSettle();
      expect($(ProjectsScreen.titleKey), findsOneWidget);
    });

    phoneCase('R10: a description stops at 2,000 characters, and what was typed stays on the form', ($) async {
      await onTheForm($);
      await $.fill(NewProjectScreen.descriptionKey, 'و' * 2001);
      expect($.typed(NewProjectScreen.descriptionKey).length, 2000);
    });

    phoneCase('without a network the form says so, and nothing changes', ($) async {
      await onTheForm($);
      final project = 'Project ${Given.unique()}';
      await $.fill(NewProjectScreen.nameKey, project);
      await Pc.cutNetwork();
      await send($);
      await $.says(NewProjectScreen.messageKey, $.words.projectsNoConnection);
      expect($.typed(NewProjectScreen.nameKey), project);
    });
  });
}

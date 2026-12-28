// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';

import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/steps.dart';

/// A map link no place answers, which a project's location may hold.
const mapLink = 'https://maps.app.goo.gl/AbC123xYz';

void main() {
  phoneClass('More info and the description (UC-006)', () {
    phoneCase('R8, redix-api #208 R1: everyone in the project reads More info and its description, gray for whoever may not describe it', ($) async {
      final manager = await Given.manager(description: 'ثلاث فلل في حي الياسمين.');
      final member = await Given.member(manager);
      await $.onMoreInfo(member);
      await $.reach($(ProjectInfoScreen.descriptionKey));
      expect(($.typed(ProjectInfoScreen.descriptionKey), $.isEnabled(ProjectInfoScreen.descriptionKey)), ('ثلاث فلل في حي الياسمين.', false));
    });

    phoneCase('R3: whoever edits the project saves a description', ($) async {
      final manager = await Given.manager(project: 'مشروع B', units: ['الفلة الشرقية', 'الفلة الشمالية'], description: 'ثلاث فلل في حي الياسمين.');
      await $.onMoreInfo(manager);
      expect($.typed(ProjectInfoScreen.descriptionKey), 'ثلاث فلل في حي الياسمين.');
      await $.fill(ProjectInfoScreen.descriptionKey, 'ثلاث فلل في حي الياسمين، التسليم ديسمبر 2027.');
      await $.tapOn(ProjectInfoScreen.saveDescriptionKey);
      await $(messageKeyOf('projectInfo.saved').label).waitUntilExists();
      await $.picture('project-info');
      await $.restartApp();
      await $.openProject(manager.projectId);
      await $.tapOn(HomeScreen.projectInfoKey(manager.projectId));
      await $.reach($(ProjectInfoScreen.descriptionKey));
      expect($.typed(ProjectInfoScreen.descriptionKey), 'ثلاث فلل في حي الياسمين، التسليم ديسمبر 2027.');
    });

    phoneCase('More info shows the project it was opened from', ($) async {
      final mine = await Given.manager();
      final other = await Given.manager();
      await Given.joined(mine, by: other);
      await $.onTheList(mine);
      await $.openProject(other.projectId);
      await $.tapOn(HomeScreen.projectInfoKey(other.projectId));
      await $.says(ProjectInfoScreen.nameKey, other.projectName);
    });

    phoneCase('R12: saving says "Description saved."', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.fill(ProjectInfoScreen.descriptionKey, 'فيلتان');
      await $.tapOn(ProjectInfoScreen.saveDescriptionKey);
      await $.says(messageKeyOf('projectInfo.saved').label, $.words.projectInfoSaved);
    });

    phoneCase('R3: an empty description clears it', ($) async {
      final manager = await Given.manager(description: 'فيلتان');
      final member = await Given.member(manager);
      await $.onMoreInfo(manager);
      await $.fill(ProjectInfoScreen.descriptionKey, '');
      await $.tapOn(ProjectInfoScreen.saveDescriptionKey);
      await $(messageKeyOf('projectInfo.saved').label).waitUntilExists();
      await $.back();
      await $.back();
      await $.signOutFromTheList();
      await $.signIn(member.email);
      await $.openProject(member.projectId);
      await $.tapOn(HomeScreen.projectInfoKey(member.projectId));
      await $.reach($(ProjectInfoScreen.descriptionKey));
      expect($.typed(ProjectInfoScreen.descriptionKey), isEmpty);
    });

    phoneCase('R10: a description of exactly 2,000 characters is kept', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.fill(ProjectInfoScreen.descriptionKey, 'و' * 2000);
      await $.tapOn(ProjectInfoScreen.saveDescriptionKey);
      await $.says(messageKeyOf('projectInfo.saved').label, $.words.projectInfoSaved);
      expect($.typed(ProjectInfoScreen.descriptionKey).length, 2000);
    });

    phoneCase('redix-api #93 R1: More info shows the start date, status and units in order, and the home shows none of them', ($) async {
      final manager = await Given.manager(units: ['الفلة الغربية', 'الفلة الجنوبية']);
      await $.onTheHome(manager);
      expect($(find.text('الفلة الغربية')), findsNothing);
      await $.tapOn(HomeScreen.projectInfoKey(manager.projectId));
      await $.reach($(ProjectInfoScreen.nameKey));
      await $.says(ProjectInfoScreen.detailsKey, '${$.words.projectsStartDate} ${formatDate(DateTime.now())}');
      await $.says(ProjectInfoScreen.statusKey.label, $.words.projectsActive);
      final first = await $.idOf('projectInfo.unit.', () => Given.unitNamed(manager, 'الفلة الغربية'));
      final second = await $.idOf('projectInfo.unit.', () => Given.unitNamed(manager, 'الفلة الجنوبية'));
      expect($.tester.getTopLeft(find.byKey(ProjectInfoScreen.unitKey(first))).dy, lessThan($.tester.getTopLeft(find.byKey(ProjectInfoScreen.unitKey(second))).dy));
    });

    phoneCase('R8, redix-api #208 R1: without editing the project its description, Add unit and Close stand gray', ($) async {
      final manager = await Given.manager(units: ['الفلة الغربية']);
      final member = await Given.member(manager);
      await $.onMoreInfo(member);
      await $.reach($(ProjectInfoScreen.addUnitKey));
      for (final key in [ProjectInfoScreen.addUnitKey, ProjectInfoScreen.descriptionKey, ProjectInfoScreen.saveDescriptionKey, ProjectInfoScreen.closeKey]) {
        await $.goTo($(key));
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
    });

    phoneCase('R10: a description cannot pass 2,000 characters, and the count shows', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.fill(ProjectInfoScreen.descriptionKey, 'و' * 2001);
      await $.pumpAndSettle();
      expect($.typed(ProjectInfoScreen.descriptionKey).length, 2000);
      expect($.tester.widget<TextField>(find.byKey(ProjectInfoScreen.descriptionKey)).maxLength, 2000, reason: 'the field counts up to its maxLength under it');
    });

    phoneCase('R14: an unsent description says why and keeps what was typed', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.fill(ProjectInfoScreen.descriptionKey, 'فيلتان');
      await Pc.cutNetwork();
      await $.tapOn(ProjectInfoScreen.saveDescriptionKey);
      await $.says(messageKeyOf('projects.noConnection').label, $.words.projectsNoConnection);
      expect($.typed(ProjectInfoScreen.descriptionKey), 'فيلتان');
    });

    phoneCase('UC-071, UC-073 R17 (the owner, 8 Dec 2026): More info holds the project files, and once it is finished Import and Retrieve are gray', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.goTo($(ProjectInfoScreen.retrieveKey));
      for (final button in [ProjectInfoScreen.exportTablesKey, ProjectInfoScreen.importFileKey, ProjectInfoScreen.archiveKey, ProjectInfoScreen.retrieveKey]) {
        expect($.isEnabled(button), isTrue);
      }
      await $.back();
      await Given.closed(manager);
      await $.onMoreInfo(manager);
      await $.goTo($(ProjectInfoScreen.retrieveKey));
      expect($.isEnabled(ProjectInfoScreen.exportTablesKey), isTrue);
      expect($.isEnabled(ProjectInfoScreen.archiveKey), isTrue);
      expect($.isEnabled(ProjectInfoScreen.importFileKey), isFalse);
      expect($.isEnabled(ProjectInfoScreen.retrieveKey), isFalse);
    });

    phoneCase('redix-api #194 R2, R7: whoever edits the project keeps a map link, and More info offers to open it', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.says(ProjectInfoScreen.noLocationKey, $.words.projectInfoNoLocation);
      await $.menuChoice(ProjectInfoScreen.locationMenuKey, ProjectInfoScreen.changeLocationKey);
      await $.saveName(mapLink);
      await $.says(ProjectInfoScreen.openLocationKey.label, $.words.projectInfoOpenLocation);
      expect($(ProjectInfoScreen.noLocationKey), findsNothing);
    });

    phoneCase('redix-api #194 R6: Open in maps opens the link outside the app', ($) async {
      final manager = await Given.manager();
      await Given.located(manager, mapLink);
      await $.onMoreInfo(manager);
      await $.leavesTheAppBy(ProjectInfoScreen.openLocationKey);
      await $.reach($(ProjectInfoScreen.openLocationKey));
    });

    phoneCase('redix-api #194 R9: a link that is not https, holds a space or passes 2,000 characters is refused in the dialog, with nothing sent', ($) async {
      final manager = await Given.manager();
      await $.onMoreInfo(manager);
      await $.menuChoice(ProjectInfoScreen.locationMenuKey, ProjectInfoScreen.changeLocationKey);
      await Pc.cutNetwork();
      for (final link in ['حي الياسمين، الرياض', 'https://maps.google.com/?q=Al Yasmin', 'https://${'a' * 1993}']) {
        await $.saveName(link);
        await $.says(ChangeDialog.messageKey, $.words.projectsInvalidLocation);
        expect($.typed(OneFieldDialog.fieldKey), link);
      }
    });

    phoneCase('redix-api #194 R6, #208 R12: everyone in the project reads the location, its ⋮ holding the change gray', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await Given.located(manager, mapLink);
      await $.onMoreInfo(member);
      await $.says(ProjectInfoScreen.openLocationKey.label, $.words.projectInfoOpenLocation);
      await $.tapOn(ProjectInfoScreen.locationMenuKey);
      expect($.isEnabled(ProjectInfoScreen.changeLocationKey), isFalse);
    });

    phoneCase('redix-api #208 R1, R6: without editing or deleting units a unit\'s ⋮ holds Rename and Delete gray', ($) async {
      final manager = await Given.manager(units: ['الفلة الغربية']);
      final unit = await Given.unitNamed(manager, 'الفلة الغربية');
      final member = await Given.member(manager);
      await $.onMoreInfo(member);
      await $.reach($(ProjectInfoScreen.unitKey(unit)));
      await $.tapOn(ProjectInfoScreen.unitMenuKey(unit));
      for (final key in [ProjectInfoScreen.renameUnitKey, ProjectInfoScreen.unitRowKey(unit).delete]) {
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
    });
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_file_loading.dart';
import 'package:redix/projects/project_file_refusals_screen.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/project_tables.dart';
import '../support/steps.dart';

/// The name of the made-up project file in the phone's Downloads.
const _fileName = 'project-file-test.json';

/// A made-up project file (redix-api #132, #193): one new category with one new item, whose table holds a purchase paid from [account] on today's date, what [account] really
/// held, and report 3. Nothing in it is real.
List<int> _projectFile(String account, {String rowAccount = ''}) {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  return utf8.encode(jsonEncode({
    'format': 'redix.project',
    'version': 4,
    'project': 'مشروع الاختبار',
    'report': {'number': 3, 'date': today, 'time': '00:00'},
    'lists': <Object>[],
    'columnSets': [
      {
        'name': 'أعمدة الاختبار',
        'columns': [
          {'name': 'الوصف', 'holds': 'description', 'isRequired': false, 'showInReports': true},
          {'name': 'التاريخ', 'holds': 'entryDate', 'isRequired': true, 'showInReports': true},
          {'name': 'نوع الحركة', 'holds': 'movement', 'isRequired': true, 'showInReports': true},
          {'name': 'الحساب', 'holds': 'account', 'isRequired': true, 'showInReports': true},
          {'name': 'طريقة الدفع', 'holds': 'paymentMethod', 'isRequired': false, 'showInReports': false},
          {'name': 'التكلفة', 'holds': 'entryAmount', 'isRequired': true, 'showInReports': true},
        ],
      },
    ],
    'categories': [
      {
        'name': 'فئة الاختبار',
        'isRevenue': false,
        'items': [
          {
            'name': 'بند الاختبار',
            'side': 'expenses',
            'tables': [
              {
                'name': 'بند الاختبار',
                'columnSet': 'أعمدة الاختبار',
                'rows': [
                  {'الوصف': 'صنف', 'التاريخ': today, 'نوع الحركة': 'إضافة مبلغ', 'الحساب': rowAccount.isEmpty ? account : rowAccount, 'طريقة الدفع': 'شبكة', 'التكلفة': 125},
                ],
              },
            ],
          },
        ],
      },
    ],
    'accounts': [
      {'name': account, 'type': 'bank', 'actualBalance': -125},
    ],
    'paymentMethods': <Object>[],
    'suppliers': <Object>[],
  }));
}

/// Picks [bytes] as a file to import into [manager]'s project.
Future<void> pickToImport(PatrolIntegrationTester $, Person manager, List<int> bytes) async {
  await $.onTheHome(manager);
  await $.goTo($(HomeScreen.importFileKey(manager.projectId)));
  await $.pickFromThePhone(HomeScreen.importFileKey(manager.projectId), _fileName, bytes);
}

/// Says yes to importing the file picked, once the question says what it adds.
Future<void> sayYes(PatrolIntegrationTester $) async {
  await $(ConfirmDialog.titleKey).waitUntilVisible();
  await $.picture('project-file-confirm');
  await $.tapOn(ConfirmDialog.confirmKey);
}

void main() {
  phoneClass('Import a file (UC-071, redix-api #132, #193)', () {
    phoneCase('AC-57.1: the file is asked about, then imported; the bar says one entry in one table and report 3, and the button stays', ($) async {
      final manager = await Given.manager();
      final account = 'حساب ${manager.projectName}';
      await Given.account(manager, name: account);

      await pickToImport($, manager, _projectFile(account));
      await sayYes($);

      await $.reach($(importedKey.label));
      await $.picture('project-file-loaded');
      expect(await Given.entries(manager), hasLength(1));
      await $.goTo($(HomeScreen.importFileKey(manager.projectId)));
      expect($.isEnabled(HomeScreen.importFileKey(manager.projectId)), isTrue);
    });

    phoneCase('redix-api #193 G7: a file the project has everything of says so and adds nothing', ($) async {
      final manager = await Given.manager();

      await pickToImport($, manager, utf8.encode(projectTables));

      await $(ConfirmDialog.titleKey).waitUntilVisible();
      await $.saysContaining(ConfirmDialog.explanationKey, $.words.projectsImportNothing);
    });

    phoneCase('AC-57.5: a row naming an account the project lacks opens the refused list, and nothing is saved', ($) async {
      final manager = await Given.manager();
      final account = 'حساب ${manager.projectName}';
      await Given.account(manager, name: account);

      await pickToImport($, manager, _projectFile(account, rowAccount: 'حساب غير موجود'));

      await $(ProjectFileRefusalsScreen.headingKey).waitUntilVisible();
      await $.says(ProjectFileRefusalsScreen.refusalKey(0).title, 'فئة الاختبار · بند الاختبار · بند الاختبار · #1');
      await $.saysContaining(ProjectFileRefusalsScreen.refusalKey(0).subtitle, 'حساب غير موجود');
      await $.picture('project-file-refused');
      await $.back();
      await $.goTo($(HomeScreen.importFileKey(manager.projectId)));
      expect($.isEnabled(HomeScreen.importFileKey(manager.projectId)), isTrue);
      expect(await Given.entries(manager), isEmpty);
    });

    phoneCase('AC-57.9: any other JSON file is not a project file, and the bar says so', ($) async {
      final manager = await Given.manager();

      await pickToImport($, manager, utf8.encode('{"name": "not a project"}'));

      await $.messageShows('projects.loadFile.notAProjectFile');
      expect($(ConfirmDialog.dialogKey), findsNothing);
    });

    phoneCase('AC-57.2, UC-073 D2: someone without «ملفات المشروع» has no تصدير الجداول and no استيراد ملف', ($) async {
      final member = await Given.member(await Given.manager());
      await $.onTheHome(member);
      await $.goTo($(HomeScreen.myPermissionsKey(member.projectId)));
      expect(await $.anyProjectSettingPage(HomeScreen.exportTablesKey(member.projectId)), isFalse);
      expect(await $.anyProjectSettingPage(HomeScreen.importFileKey(member.projectId)), isFalse);
    });
  });
}

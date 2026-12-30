// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/format/parts_line.dart';
import 'package:redix/history/my_history_screen.dart';
import 'package:redix/history/project_history_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/search_icons.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/search_steps.dart';
import '../support/steps.dart';

/// UC-069, redix-api #86: «سجل المشروع» and «سجلي» on the phone, against the API.
void main() {
  phoneClass('UC-069: «سجل المشروع» and «سجلي» (redix-api #86)', () {
    phoneCase('R1, R2: «سجل المشروع» opens from Project settings and says each action once, by whom', ($) async {
      final manager = await Given.manager();
      final name = 'حساب ${Given.unique()}';
      await Given.account(manager, name: name);
      final line = (await Given.history(manager, 'history')).firstWhere((line) => line['thing'] == 'account' && line['name'] == name)['id'] as int;
      await $.fromTheHome(manager, HomeScreen.projectHistoryKey(manager.projectId));
      await $.reach($(SearchIcons.searchKey));
      await $.says(ProjectHistoryScreen.lineKey(line).title, '${$.words.historyActionCreated} ${$.words.historyThingAccount} $name');
    });

    phoneCase('R3, R13: someone holding the permission without seeUsers sees no permission line, and the person chip keeps one member\'s lines', ($) async {
      final manager = await Given.manager();
      final reader = await Given.member(manager, permissions: [Permission.seeProjectHistory]);
      final name = 'حساب ${Given.unique()}';
      await Given.account(manager, name: name);
      final lines = await Given.history(reader, 'history');
      expect(lines.where((line) => line['thing'] == 'permission'), isEmpty);
      final account = lines.firstWhere((line) => line['thing'] == 'account' && line['name'] == name)['id'] as int;
      await $.fromTheHome(reader, HomeScreen.projectHistoryKey(reader.projectId));
      await $.reach($(ProjectHistoryScreen.lineKey(account)));
      await $.chooseIn(ProjectHistoryScreen.personChoiceKey, ProjectHistoryScreen.personKey(reader.id));
      await $.gone($(ProjectHistoryScreen.lineKey(account)));
    });

    phoneCase('redix-api #212 R1, R7, #235 R5: the project history comes a page of the API\'s page size at a time, and scrolling to the end reads the next', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      for (var entry = 1; entry <= 50; entry++) {
        await Given.entry(manager, amount: entry, accountId: account);
      }
      final firstPage = await Given.history(manager, 'history');
      final nextPageFirst = (await Given.history(manager, 'history?before=${firstPage.last['id']}')).first['id'] as int;
      await $.fromTheHome(manager, HomeScreen.projectHistoryKey(manager.projectId));
      expect($(ProjectHistoryScreen.lineKey(nextPageFirst)), findsNothing);
      // Dragged slowly, since a quick drag flings the list past lines it never builds (redix-api #232 R12).
      await $(ProjectHistoryScreen.lineKey(nextPageFirst)).scrollTo(view: $.scrolledList, step: 300, maxScrolls: 30, dragDuration: const Duration(milliseconds: 600));
      expect($(ProjectHistoryScreen.lineKey(nextPageFirst)), findsOneWidget);
    });

    phoneCase('findings row 465: a choice added to a list column on its own is a line of its own, «خيار العمود», naming its column', ($) async {
      final manager = await Given.manager();
      final column = 'Grade ${Given.unique()}';
      final grade = await Given.column(manager, column, holds: 'list', choices: ['A']);
      final choice = 'B ${Given.unique()}';
      await Given.choice(manager, grade['id'] as String, choice);
      final line = (await Given.history(manager, 'history')).firstWhere((line) => line['thing'] == 'columnChoice');
      expect([line['action'], line['name'], line['about']], ['created', choice, column]);
      await $.fromTheHome(manager, HomeScreen.projectHistoryKey(manager.projectId));
      await $.reach($(SearchIcons.searchKey));
      await $.says(ProjectHistoryScreen.lineKey(line['id'] as int).title, partsLine(['${$.words.historyActionCreated} ${$.words.historyThingColumnChoice} $choice', column]));
    });

    phoneCase('redix-api findings row 523: a changed location is a line of its own kind, «موقع المشروع», naming the project', ($) async {
      final manager = await Given.manager();
      await Given.located(manager, 'https://maps.app.goo.gl/${Given.unique()}');
      final line = (await Given.history(manager, 'history')).firstWhere((line) => line['thing'] == 'projectLocation');
      await $.fromTheHome(manager, HomeScreen.projectHistoryKey(manager.projectId));
      await $.reach($(SearchIcons.searchKey));
      await $.says(ProjectHistoryScreen.lineKey(line['id'] as int).title, '${$.words.historyActionChanged} ${$.words.historyThingProjectLocation} ${manager.projectName}');
    });

    phoneCase('R9: «سجلي» opens from Shared settings and shows one\'s own sign-in', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager, permissions: [Permission.readProject]);
      await $.onTheHome(member);
      final signIn = (await Given.myHistory(member)).firstWhere((line) => line['kind'] == 'signIn')['id'] as int;
      await $.tapOn(HomeScreen.sharedSettingsKey(member.projectId));
      await $.tapOn(SharedSettingsScreen.myHistoryKey);
      await $.says(MyHistoryScreen.lineKey(signIn).title, $.words.historyLoginSignIn);
    });
  });
}

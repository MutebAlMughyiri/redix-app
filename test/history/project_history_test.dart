// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/history/my_history_screen.dart';
import 'package:redix/history/project_history_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  /// Starts the app signed in as [api]'s user, on a screen tall enough for every filter's list, and opens the first project.
  Future<void> openAsTheUser(WidgetTester tester, FakeApi api) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = '{"accessToken": "kept-access", "refreshToken": "kept-refresh", "userId": "${api.userId}"}';
    await pumpRedix(tester, api, stored: {'session': session});
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
  }

  /// Opens the chip [chip] and taps [value] in its list, closing the list when it stays open, as a list of many choices does.
  Future<void> choose(WidgetTester tester, FakeApi api, Key chip, Key value) async {
    await tester.ensureVisible(find.byKey(chip));
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(find.byKey(chip)));
    await act(tester, api, () => tester.tap(find.byKey(value)));
    if (tester.widget<Icon>(find.byKey(chip.icon)).icon == Icons.arrow_drop_up) {
      await act(tester, api, () => tester.tap(find.byKey(chip)));
    }
  }

  Future<FakeApi> openProjectHistory(WidgetTester tester, {void Function(FakeApi api)? arrange}) async {
    final api = FakeApi()..addProject('مشروع A', permissions: const ['readProject', 'seeProjectHistory']);
    arrange?.call(api);
    await openAsTheUser(tester, api);
    await scrollAndTap(tester, api, HomeScreen.projectHistoryKey('project-0'));
    return api;
  }

  group('redix-api #86: «سجل المشروع» and «سجلي»', () {
    testWidgets('R7: Project settings opens «سجل المشروع» of the project, for whoever holds its permission', (tester) async {
      final api = await openProjectHistory(tester);
      expect(find.byType(ProjectHistoryScreen), findsOneWidget);
      expect(api.historyReads.last.path, '/projects/project-0/history');
    });

    testWidgets('D5: a line says what was done to what, its name and what else it names, then who and when', (tester) async {
      await openProjectHistory(
        tester,
        arrange: (api) => api
          ..addProjectHistoryLine('project-0', 'changed', 'account', name: 'بنك A', area: 'accounts', nameWas: 'الأهلي')
          ..addProjectHistoryLine('project-0', 'given', 'permission', name: 'approveEntries', area: 'people', about: 'سارة')
          ..addProjectHistoryLine('project-0', 'created', 'transfer', area: 'accounts', from: 'بنك A', to: 'الصندوق', amount: 5000),
      );
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).title), 'en history.action.changed en history.thing.account بنك A · en history.nameWas');
      expect(text(tester, ProjectHistoryScreen.lineKey(3999).title), 'en history.action.given en history.thing.permission en permissions.approveEntries · سارة');
      expect(text(tester, ProjectHistoryScreen.lineKey(3998).title), startsWith('en history.action.created en history.thing.transfer · en history.fromTo · '));
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).subtitle), startsWith('A · '));
    });

    testWidgets('redix-api #106: a table ticked or unticked for a person is a line naming the table and the person, and the list still reads', (tester) async {
      await openProjectHistory(
        tester,
        arrange: (api) => api
          ..addProjectHistoryLine('project-0', 'created', 'tableSight', name: 'التسليح', area: 'people', about: 'سارة')
          ..addProjectHistoryLine('project-0', 'changed', 'account', name: 'بنك A', area: 'accounts'),
      );
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).title), 'en history.action.created en history.thing.tableSight التسليح · سارة');
      expect(text(tester, ProjectHistoryScreen.lineKey(3999).title), startsWith('en history.action.changed en history.thing.account بنك A'));
    });

    testWidgets('redix-api #202: a request to join the project is a line naming who asked, and the history still reads', (tester) async {
      await openProjectHistory(
        tester,
        arrange: (api) => api
          ..addProjectHistoryLine('project-0', 'sent', 'joinRequest', name: 'سارة', area: 'people')
          ..addProjectHistoryLine('project-0', 'changed', 'account', name: 'بنك A', area: 'accounts'),
      );
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).title), 'en history.action.sent en history.thing.joinRequest سارة');
      expect(text(tester, ProjectHistoryScreen.lineKey(3999).title), startsWith('en history.action.changed en history.thing.account بنك A'));
    });

    testWidgets('the owner, 29 Dec 2026: a history the server answered with a line this version does not read says its answer could not be read, not to check the network', (tester) async {
      await openProjectHistory(tester, arrange: (api) => api.addProjectHistoryLine('project-0', 'changed', 'thingOfANewerVersion', area: 'entries'));
      expect(text(tester, ApiListBody.messageKey), 'en common.answerNotRead');
    });

    testWidgets('the owner, 29 Dec 2026: a history that could not reach the server asks to check the network', (tester) async {
      await openProjectHistory(tester, arrange: (api) => api.unreachable.add('/projects/project-0/history'));
      expect(text(tester, ApiListBody.messageKey), 'en history.loadFailed');
    });

    testWidgets('redix-api #196: a column, a choice of it and a table are lines naming them', (tester) async {
      await openProjectHistory(
        tester,
        arrange: (api) => api
          ..addProjectHistoryLine('project-0', 'created', 'column', name: 'الوحدة', area: 'structure')
          ..addProjectHistoryLine('project-0', 'created', 'columnChoice', name: 'طن', area: 'structure', about: 'الوحدة')
          ..addProjectHistoryLine('project-0', 'created', 'table', name: 'جدول أ', area: 'structure'),
      );
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).title), 'en history.action.created en history.thing.column الوحدة');
      expect(text(tester, ProjectHistoryScreen.lineKey(3999).title), 'en history.action.created en history.thing.columnChoice طن · الوحدة');
      expect(text(tester, ProjectHistoryScreen.lineKey(3998).title), 'en history.action.created en history.thing.table جدول أ');
    });

    testWidgets("UC-073 D9, findings row 418: a project archived and one retrieved, the moment of its archive said as a person reads one, on the project's clock", (tester) async {
      await openProjectHistory(
        tester,
        arrange: (api) => api
          ..addProjectHistoryLine('project-0', 'archived', 'project', name: 'مشروع A', area: 'project')
          ..addProjectHistoryLine('project-0', 'retrieved', 'project', name: 'مشروع A', area: 'project', about: '2026-11-11T18:15:04Z'),
      );
      expect(text(tester, ProjectHistoryScreen.lineKey(4000).title), 'en history.action.archived en history.thing.project مشروع A');
      expect(text(tester, ProjectHistoryScreen.lineKey(3999).title), 'en history.action.retrieved en history.thing.project مشروع A · 11.11.2026 21:15');
    });

    testWidgets('R5, R13: the kind chip asks for one kind of record, and the person chip for «أنا» or one member, keeping the kind', (tester) async {
      final api = await openProjectHistory(tester, arrange: (api) => api..addMember('user-sara', 'سارة')..addMember(api.userId, 'A'));
      await openFilters(tester, api);
      await choose(tester, api, ProjectHistoryScreen.kindChoiceKey, ProjectHistoryScreen.kindKey('accounts'));
      expect(api.historyReads.last.queryParameters['area'], 'accounts');
      expect(text(tester, ProjectHistoryScreen.kindChoiceKey.label), 'en history.kind: en history.area.accounts');

      await choose(tester, api, ProjectHistoryScreen.personChoiceKey, ProjectHistoryScreen.personKey(api.userId));
      expect(api.historyReads.last.queryParameters['by'], api.userId);
      expect(text(tester, ProjectHistoryScreen.personChoiceKey.label), 'en history.person: en history.me');

      await choose(tester, api, ProjectHistoryScreen.personChoiceKey, ProjectHistoryScreen.personKey('user-sara'));
      expect(api.historyReads.last.queryParameters['by'], 'user-sara');
      expect(api.historyReads.last.queryParameters['area'], 'accounts');
    });

    testWidgets("the owner, 29 Dec 2026: «سجلي» opened from the project list says its times on the phone's own clock, since no project is open", (tester) async {
      final api = FakeApi()
        ..addProject('مشروع A')
        ..addMyHistoryLine('google', area: 'signIn', by: 'محمد');
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpRedix(tester, api, stored: {'session': '{"accessToken": "kept-access", "refreshToken": "kept-refresh", "userId": "${api.userId}"}'});
      await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.sharedSettingsKey)));
      await scrollAndTap(tester, api, SharedSettingsScreen.myHistoryKey);

      expect(text(tester, MyHistoryScreen.lineKey(5000).subtitle), 'محمد · ${formatMoment(DateTime.utc(2026, 11, 18, 7, 58).toLocal())}');
    });

    testWidgets("findings row 418: «سجلي» opened inside a project says its times on that project's clock, whatever the phone's", (tester) async {
      final api = FakeApi()..addMyHistoryLine('google', area: 'signIn', by: 'محمد');
      api.addProject('مشروع A')['utcOffsetMinutes'] = 480;
      await openAsTheUser(tester, api);
      await openSettings(tester, api);
      await scrollAndTap(tester, api, SharedSettingsScreen.myHistoryKey);

      expect(text(tester, MyHistoryScreen.lineKey(5000).subtitle), 'محمد · 18.11.2026 15:58');
    });

    testWidgets('R9: Shared settings opens «سجلي», whose lines say what happened to one\'s login and who did it, filtered by its own kinds', (tester) async {
      final api = FakeApi()
        ..addProject('مشروع A')
        ..addMyHistoryLine('google', area: 'signIn', by: 'محمد')
        ..addMyHistoryLine('changed', area: 'details', about: 'sara@example.com');
      await openAsTheUser(tester, api);
      await openSettings(tester, api);
      await scrollAndTap(tester, api, SharedSettingsScreen.myHistoryKey);
      expect(find.byType(MyHistoryScreen), findsOneWidget);
      expect(text(tester, MyHistoryScreen.lineKey(5000).title), 'en history.login.google');
      expect(text(tester, MyHistoryScreen.lineKey(5000).subtitle), startsWith('محمد · '));
      expect(text(tester, MyHistoryScreen.lineKey(4999).title), 'en history.login.changed · sara@example.com');

      await openFilters(tester, api);
      await act(tester, api, () => tester.tap(find.byKey(MyHistoryScreen.kindChoiceKey)));
      expect(find.byKey(MyHistoryScreen.kindKey('accounts')), findsNothing);
      await act(tester, api, () => tester.tap(find.byKey(MyHistoryScreen.kindChoiceKey)));
      await choose(tester, api, MyHistoryScreen.kindChoiceKey, MyHistoryScreen.kindKey('signIn'));
      expect(api.historyReads.last.queryParameters['area'], 'signIn');
      expect(find.byKey(MyHistoryScreen.lineKey(4999)), findsNothing);

      await tester.ensureVisible(find.byKey(MyHistoryScreen.personChoiceKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(MyHistoryScreen.personChoiceKey)));
      expect(find.byKey(MyHistoryScreen.personKey('')), findsOneWidget);
      expect(text(tester, MyHistoryScreen.personKey(api.userId).label), 'en history.me');
    });
  });
}

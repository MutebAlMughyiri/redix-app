// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/join_requests/join_project_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/reason_sheet.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/join_requests/join_request_screen.dart';
import 'package:redix/join_requests/join_requests_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('Join a project by its UUID, and Copy UUID on More info (UC-075, redix-api #202)', () {
    phoneCase('R1, R3, R8, R16: Access existing project sends a UUID, a malformed one refused before sending, and the list shows it waiting with no name', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      await $.startApp();
      await $.signIn(person.email);
      await $.tapOn(ProjectsScreen.joinKey);
      await $.fill(JoinProjectScreen.projectIdKey, manager.projectId);
      await $.picture('join-project');

      await $.fill(JoinProjectScreen.projectIdKey, '01a2530c-41f9');
      await $.tapOn(JoinProjectScreen.sendKey);
      await $(JoinProjectScreen.messageKey).waitUntilVisible();
      expect(await Given.joinRequestsOf(person), isEmpty);

      await $.fill(JoinProjectScreen.projectIdKey, manager.projectId);
      await $.tapOn(JoinProjectScreen.sendKey);
      await $.messageShows('joinProject.sent');
      final request = (await Given.joinRequestsOf(person)).single['id'] as String;
      await $.says(ProjectsScreen.joinRequestKey(request).subtitle, manager.projectId);
      await $(ProjectsScreen.withdrawKey(request)).waitUntilVisible();
      expect($(ProjectsScreen.cardKey(manager.projectId)), findsNothing);
    });

    phoneCase('R7, D3, G7: the user manager finds the request in «طلبات الانضمام», and someone without seeJoinRequests finds it gray (redix-api #208 R1)', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.says(JoinRequestsScreen.rowKey(request).title, person.displayName);
      await $.saysContaining(JoinRequestsScreen.rowKey(request).subtitle, person.email);
      await $.picture('join-requests');

      final member = await Given.member(manager);
      await $.onTheHome(member);
      expect(await $.anyProjectSettingPage(HomeScreen.joinRequestsKey(member.projectId)), isTrue);
      expect($.isEnabled(HomeScreen.joinRequestsKey(member.projectId)), isFalse);
    });

    phoneCase('R6, D2, G2, R8: approving with ticks lets the person in holding what was ticked, the project in the request\'s place on their list', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.tapOn(JoinRequestsScreen.approveKey(request));
      await $.says(JoinRequestScreen.personKey.title, person.displayName);
      expect($.isTicked(JoinRequestScreen.permissionKey(Permission.readProject)), isTrue);
      await $.fill(JoinRequestScreen.roleNameKey, 'مهندس الموقع');
      await $.tapOn(JoinRequestScreen.permissionKey(Permission.recordEntries).body);
      await $.picture('join-request');
      await $.tapOn(JoinRequestScreen.approveKey);

      await $.messageShows('joinRequest.approved');
      await $.gone($(JoinRequestsScreen.rowKey(request)));
      expect(await Given.permissionsOf(manager, person.email), containsAll(['readProject', 'recordEntries']));

      await $.startApp();
      await $.signIn(person.email);
      await $(ProjectsScreen.cardKey(manager.projectId)).waitUntilVisible();
      expect($(ProjectsScreen.joinRequestKey(request)), findsNothing);
    });

    phoneCase('D4: a rejection\'s reason shows on the person\'s row until dismissed', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.tapOn(JoinRequestsScreen.rejectKey(request));
      await $.fill(ReasonSheet.reasonKey, 'اكتمل الفريق');
      await $.tapOn(ReasonSheet.sendKey);
      await $.messageShows('joinRequest.rejected');

      await $.startApp();
      await $.signIn(person.email);
      await $.saysContaining(ProjectsScreen.joinRequestKey(request).title, 'اكتمل الفريق');
      await $.tapOn(ProjectsScreen.dismissKey(request));
      await $.gone($(ProjectsScreen.joinRequestKey(request)));
      expect(await Given.joinRequestsOf(person), isEmpty);
    });

    phoneCase('D4: Reject on the request\'s own screen asks why too, stays there when nothing is sent, and goes back to the list once refused', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.tapOn(JoinRequestsScreen.approveKey(request));
      await $.tapOn(JoinRequestScreen.rejectKey);
      await $.reach($(ReasonSheet.reasonKey));
      await $.back();
      await $.says(JoinRequestScreen.personKey.title, person.displayName);

      await $.tapOn(JoinRequestScreen.rejectKey);
      await $.fill(ReasonSheet.reasonKey, 'اكتمل الفريق');
      await $.tapOn(ReasonSheet.sendKey);
      await $.messageShows('joinRequest.rejected');
      await $.reach($(ScreenTitle.titleKey));
      expect($(JoinRequestScreen.personKey), findsNothing);
      expect($(JoinRequestsScreen.rowKey(request)), findsNothing);
    });

    phoneCase('R6: a request taken back while its screen is open is not let in, and the screen says why', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.tapOn(JoinRequestsScreen.approveKey(request));
      await $.says(JoinRequestScreen.personKey.title, person.displayName);
      await Given.joinWithdrawn(person, request);
      await $.tapOn(JoinRequestScreen.approveKey);
      await $.reach($(JoinRequestScreen.messageKey));
      expect($(JoinRequestScreen.messageKey).text, isNot(contains('users.')));
    });

    phoneCase('redix-api #107 R2: a role name longer than the API keeps is refused before anything is sent, and the request still waits', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.fromTheHome(manager, HomeScreen.joinRequestsKey(manager.projectId));
      await $.tapOn(JoinRequestsScreen.approveKey(request));
      await $.fill(JoinRequestScreen.roleNameKey, 'م' * 51);
      await $.tapOn(JoinRequestScreen.approveKey);
      await $.says(JoinRequestScreen.messageKey, $.words.usersInvalidRoleName);
      expect((await Given.joinRequestsOf(person)).map((waiting) => waiting['id']), contains(request));
    });

    phoneCase('D4: Withdraw takes a waiting request back', ($) async {
      final manager = await Given.manager();
      final person = await Given.newcomer();
      final request = await Given.askedToJoin(person, manager);
      await $.startApp();
      await $.signIn(person.email);
      await $.tapOn(ProjectsScreen.withdrawKey(request));
      await $.gone($(ProjectsScreen.joinRequestKey(request)));
      expect(await Given.joinRequestsOf(person), isEmpty);
    });

    phoneCase('R4, R9, D5: Copy UUID puts the project\'s UUID on the clipboard and says so, for a member holding nothing else', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager);
      await $.onMoreInfo(member);
      await $.says(ProjectInfoScreen.projectIdKey, member.projectId);
      await $.tapOn(ProjectInfoScreen.copyIdKey);
      await $.messageShows('projectInfo.idCopied');
      expect((await Clipboard.getData(Clipboard.kTextPlain))?.text, member.projectId);
    });

    phoneCase('redix-api #208 D32, R1: a member who sees the join requests but decides none finds Approve and Reject gray', ($) async {
      final manager = await Given.manager();
      final request = await Given.askedToJoin(await Given.newcomer(), manager);
      final member = await Given.member(manager, permissions: [Permission.seeJoinRequests]);
      await $.fromTheHome(member, HomeScreen.joinRequestsKey(member.projectId));
      await $.reach($(JoinRequestsScreen.rowKey(request)));
      for (final key in [JoinRequestsScreen.approveKey(request), JoinRequestsScreen.rejectKey(request)]) {
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
    });

    phoneCase('redix-api #208 D20: approving without granting permissions or naming roles leaves the seven ticked and grays every tick past them and the role name', ($) async {
      final manager = await Given.manager();
      final request = await Given.askedToJoin(await Given.newcomer(), manager);
      final member = await Given.member(manager, permissions: [Permission.seeJoinRequests, Permission.approveJoinRequests]);
      await $.fromTheHome(member, HomeScreen.joinRequestsKey(member.projectId));
      await $.tapOn(JoinRequestsScreen.approveKey(request));
      expect($.isEnabled(JoinRequestScreen.roleNameKey), isFalse);
      await $.goTo($(JoinRequestScreen.permissionKey(Permission.seeSummary)));
      expect($.isEnabled(JoinRequestScreen.permissionKey(Permission.seeSummary).body), isTrue);
      await $.goTo($(JoinRequestScreen.permissionKey(Permission.recordEntries)));
      expect($.isEnabled(JoinRequestScreen.permissionKey(Permission.recordEntries).body), isFalse);
    });
  });
}

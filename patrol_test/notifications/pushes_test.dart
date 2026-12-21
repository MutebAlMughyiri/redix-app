// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/words/language_switch.dart';

import '../support/given.dart';
import '../support/handed_push.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';
import 'notifications_test.dart' show bellCount, withDecision;

/// A case on a phone pushes reach through its second service, the first answering with an error (D7).
void pushCase(String name, Future<void> Function(PatrolIntegrationTester $) body) => phoneCase(name, ($) async {
  HandedPush.isOn = true;
  await body($);
});

/// The bell row of the newest notification of [kind] that [person] was told, which its push carries whole (D5).
Future<Map<String, dynamic>> rowOf(Person person, String kind) async => (await Given.notifications(person)).firstWhere((row) => row['kind'] == kind);

void main() {
  phoneClass('Pushes (UC-036, redix-app #52)', () {
    pushCase('R2: the phone\'s token is kept on its session once signed in, through the service the phone has', ($) async {
      final manager = await Given.manager();
      await Pc.markCalls();
      await $.onTheList(manager);
      expect(await Pc.callsOf(manager.id), contains('PUT /me/push'));
    });

    pushCase('R2: a token the service renews with no network does not stop the app, and the next start keeps one', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      await Pc.cutNetwork();
      HandedPush.renew();
      await $.pumpAndSettle();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      await Pc.restoreNetwork();
      await Pc.markCalls();
      await $.restartApp();
      await $.reach($(ProjectsScreen.cardKey(manager.projectId)));
      await $.until(() => bellCount($) == 1);
      expect(await Pc.callsOf(manager.id), contains('PUT /me/push'));
    });

    pushCase('R12: the token is sent again when Settings changes the language', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      GoRouter.of($.tester.element(find.byType(Scaffold).first)).go(SharedSettingsScreen.path);
      await $.goTo($(LanguageSwitch.arabicKey));
      await Pc.markCalls();
      await $(LanguageSwitch.arabicKey).tap();
      await $.pumpAndSettle();
      expect(await Pc.callsOf(manager.id), contains('PUT /me/push'));
    });

    pushCase('R3: tapping a push opens what its row in the bell opens', ($) async {
      final made = await withDecision();
      await $.onTheList(made.author);
      HandedPush.tap(await rowOf(made.author, 'entryRejected'));
      await $.says(AddEntryScreen.statusKey, $.words.entriesRejected);
    });

    pushCase('R4: the push that opens the app opens its screen', ($) async {
      final made = await withDecision();
      await $.onTheList(made.author);
      HandedPush.opens(await rowOf(made.author, 'entryRejected'));
      await $.restartApp();
      await $.says(AddEntryScreen.statusKey, $.words.entriesRejected);
    });

    pushCase('R4: tapped while signed out, it opens its screen after sign-in', ($) async {
      final manager = await Given.manager();
      final author = await Given.member(manager, permissions: [Permission.recordEntries, Permission.chargeAnyAccount]);
      final entry = await Given.entry(author, accountId: await Given.account(manager));
      await $.startApp();
      HandedPush.tap(await rowOf(manager, 'entrySubmitted'));
      await $.pumpAndSettle();
      await $.signIn(manager.email);
      await $.reach($(ApprovalsScreen.cardKey(entry)));
    });

    pushCase('R13: a push that arrives while the app is open raises the bell\'s count', ($) async {
      final manager = await Given.manager();
      final author = await Given.member(manager, permissions: [Permission.recordEntries, Permission.chargeAnyAccount]);
      final entry = await Given.entry(author, accountId: await Given.account(manager));
      await $.onTheList(author);
      await $.until(() => bellCount($) == 1);
      await Given.entryRejected(manager, entry);
      HandedPush.arrive();
      await $.until(() => bellCount($) == 2);
      expect(bellCount($), 2);
    });
  });
}

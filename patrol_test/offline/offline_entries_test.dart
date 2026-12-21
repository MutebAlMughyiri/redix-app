// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/offline/no_connection_line.dart';
import 'package:redix/offline/waiting_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/ui/api_list_body.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/offline_steps.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/search_steps.dart';
import '../support/steps.dart';

void main() {
  phoneClass('Entries with no network (UC-029)', () {
    phoneCase('without a network an entry is kept, whatever its table, and the person is told', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await $.reach($(HomeScreen.waitingKey(made.manager.projectId)));
      await Pc.restoreNetwork();
    });

    phoneCase('AC-16.1: five expenses go within a minute of the network returning', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      for (var entry = 1; entry <= 5; entry++) {
        await keepOnPhone($, made, amount: '$entry');
      }
      await Pc.restoreNetwork();
      await $.tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
      await $.pullDown();
      var sent = <String>[];
      for (var tries = 0; tries < 30 && sent.length < 5; tries++) {
        await $.tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
        await $.pump();
        sent = await Given.waitingIds(made.manager);
      }
      expect(sent, hasLength(5));
    });

    phoneCase('FR-16: a list read once answers with no network', ($) async {
      final made = await offlineProject();
      final name = 'Supplier ${Given.unique()}';
      await Given.supplier(made.manager, name: name);
      await $.onTheHome(made.manager);
      await $.tapOn(HomeScreen.suppliersKey(made.manager.projectId));
      final id = await $.idOf('suppliers.name.', () => Given.supplierNamed(made.manager, name));
      await $.back();
      await Pc.cutNetwork();
      await $.tapOn(HomeScreen.suppliersKey(made.manager.projectId));
      await $.idOf('suppliers.name.', () async => id);
    });

    phoneCase('opening a project keeps every list the sync answers', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await $.tapOn(HomeScreen.accountsKey(made.manager.projectId));
      await $(keyedBy(AccountsScreen.nameKey)).waitUntilExists();
    });

    phoneCase('a typed search looks in what was kept, whichever way the name is spelled', ($) async {
      final made = await offlineProject();
      final supplier = await Given.supplier(made.manager, name: 'أحمد للمقاولات');
      await readyOnTheHome($, made);
      await $.tapOn(HomeScreen.addEntryKey(made.manager.projectId));
      await $.pickTable(made.tableId);
      await $.tapOn(AddEntryScreen.supplierKey);
      await $.reach($(SupplierPicker.rowKey(supplier)));
      await $.tapOn(SupplierPicker.closeKey);
      await Pc.cutNetwork();
      await $.tapOn(AddEntryScreen.supplierKey);
      await $(SupplierPicker.searchKey).enterText('احمد');
      await $.reach($(SupplierPicker.rowKey(supplier)));
    });

    phoneCase('what waits survives a sign-out', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await $.signOutFromTheHome(made.manager.projectId);
      await $.reach($(SignInScreen.loginKey));
      await Pc.restoreNetwork();
      await $.signIn(made.manager.email);
      await $.openProject(made.manager.projectId);
      await $.until(() => find.byKey(HomeScreen.waitingKey(made.manager.projectId)).evaluate().isEmpty);
      await $.pullDown();
      await $.tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
      expect(await Given.waitingIds(made.manager), hasLength(1));
    });

    phoneCase('signing out forgets what was kept of the lists', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await $.signOutFromTheHome(made.manager.projectId);
      await $.reach($(SignInScreen.loginKey));
      final other = await Given.manager();
      await $.signIn(other.email);
      await $.reach($(ProjectsScreen.cardKey(other.projectId)));
      expect($(ProjectsScreen.cardKey(made.manager.projectId)), findsNothing);
    });

    phoneCase('what someone else entered neither shows nor goes', ($) async {
      final made = await offlineProject();
      final other = await otherPerson(made.manager);
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await $.signOutFromTheHome(made.manager.projectId);
      await $.reach($(SignInScreen.loginKey));
      await Pc.restoreNetwork();
      await $.signIn(other.email);
      await $.openProject(other.projectId);
      await $.pumpAndSettle();
      expect($(HomeScreen.waitingKey(other.projectId)), findsNothing);
      expect(await Given.waitingIds(made.manager), isEmpty);
    });

    phoneCase('an entry the API refuses waits for its author, and is not tried again', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Given.supplierDisabled(made.manager, made.supplier);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await Pc.restoreNetwork();
      await $.pullDown();
      await $.tapOn(HomeScreen.waitingKey(made.manager.projectId));
      final row = $(keyedBy(WaitingScreen.stateKey));
      await row.waitUntilExists();
      expect(row, findsOneWidget);
    });

    phoneCase('an entry kept with its photo goes with it once the network is back, and waits for its author when the project was finished meanwhile', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await keepOnPhone($, made, withPhoto: true);
      await Pc.restoreNetwork();
      await $.pullDown();
      await $.until(() => find.byKey(HomeScreen.waitingKey(made.manager.projectId)).evaluate().isEmpty);
      final sent = (await Given.entries(made.manager)).single['id'] as String;
      expect((await Given.openedEntry(made.manager, sent))['attachments'], hasLength(1));

      await Given.entriesApproved(made.manager, [sent]);
      await Given.closed(made.manager);
      await Pc.cutNetwork();
      await keepOnPhone($, made, withPhoto: true);
      await Pc.restoreNetwork();
      await $.pullDown();
      await $.tapOn(HomeScreen.waitingKey(made.manager.projectId));
      await $(keyedBy(WaitingScreen.stateKey)).waitUntilExists();
      expect(await Given.entries(made.manager), hasLength(1));
    });

    phoneCase('AC-16.2: a change made offline that arrives after approval says it was not applied', ($) async {
      final made = await offlineProject();
      final entry = await Given.entry(made.manager, sent: false, accountId: made.account);
      await readyOnTheHome($, made);
      await $.tapOn(EntriesScreen.rowKey(entry));
      await $.tapOn(AddEntryScreen.changeKey);
      await $.fillAmount('175');
      await Pc.cutNetwork();
      await $.sendEntry();
      await $.messageShows('expenses.keptOnPhone');
      await Pc.restoreNetwork();
      await Given.submitted(made.manager, entry);
      await Given.entriesApproved(made.manager, [entry]);
      await $.pullDown();
      await $.tapOn(HomeScreen.waitingKey(made.manager.projectId));
      await $.says(WaitingScreen.stateKey(entry), $.words.expensesEntryApproved);
    });

    phoneCase('redix-app #93 R4: from a cold start with no network, a purchase and a contractor payment go on tables never opened online', ($) async {
      final made = await offlineProject();
      final contract = await Given.contract(made.manager);
      methods = [for (final method in await Given.paymentMethods(made.manager)) method['id'] as String];
      await $.onTheHome(made.manager);
      await Pc.cutNetwork();
      await $.restartApp();
      await $.openProject(made.manager.projectId);
      await keepOnPhone($, made);
      await $.tapOn(HomeScreen.addEntryKey(made.manager.projectId));
      await $.pickTable(contract.id, search: contract.name);
      await $.fillAmount('100');
      await $.choosePayment(made.manager, made.account, methodId: methods.first);
      await $.sendEntry();
      await $.messageShows('expenses.keptOnPhone');
      await Pc.restoreNetwork();
      await $.pullDown();
      var sent = <String>[];
      for (var tries = 0; tries < 30 && sent.length < 2; tries++) {
        await $.tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
        await $.pump();
        sent = await Given.waitingIds(made.manager);
      }
      expect(sent, hasLength(2));
    });

    phoneCase('redix-app #93 R5, R6, R7: with no network one line over every screen says so, with the time of the oldest copy shown', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      expect($(NoConnectionLine.lineKey), findsNothing);
      await Pc.cutNetwork();
      await $.pullDown();
      await $(NoConnectionLine.lineKey).waitUntilExists();
      final copied = $.words.offlineLastUpdated.split('{0}').first;
      expect($.tester.widget<Text>(find.byKey(NoConnectionLine.lineKey)).data, startsWith(copied));
      await $.reach($(HomeScreen.addEntryKey(made.manager.projectId)));
      await $.tapOn(HomeScreen.suppliersKey(made.manager.projectId));
      await $(NoConnectionLine.lineKey).waitUntilExists();
      await Pc.restoreNetwork();
    });

    phoneCase('redix-app #93 R10: any answer hides the line, a refusal too', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Given.supplierDisabled(made.manager, made.supplier);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await $(NoConnectionLine.lineKey).waitUntilExists();
      await Pc.restoreNetwork();
      await $.pullDown();
      await $.gone($(NoConnectionLine.lineKey));
      await $.tapOn(HomeScreen.waitingKey(made.manager.projectId));
      await $(keyedBy(WaitingScreen.stateKey)).waitUntilExists();
      expect($(NoConnectionLine.lineKey), findsNothing);
    });

    phoneCase('redix-app #93 R9: a search on the entries with no network says it needs the network, keeping the rows it showed', ($) async {
      final made = await offlineProject();
      final entry = await Given.entry(made.manager, accountId: made.account);
      await $.fromTheHome(made.manager, HomeScreen.searchEntriesKey(made.manager.projectId));
      await $.reach($(EntriesScreen.rowKey(entry)));
      await Pc.cutNetwork();
      await $.searchFor(Given.unique());
      await $(ApiListBody.needsNetworkKey).waitUntilExists();
      await $.says(ApiListBody.needsNetworkKey, $.words.commonSearchNeedsNetwork);
      expect($(EntriesScreen.rowKey(entry)), findsOneWidget);
      await Pc.restoreNetwork();
    });
  });
}

/// Someone else in the project of [manager] who may enter expenses.
Future<Person> otherPerson(Person manager) => Given.member(manager, permissions: [Permission.recordEntries]);


// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/account_history_screen.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/accounts/transfer_dialog.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/words/word_fill.dart';

import '../app_harness.dart';

/// redix-app #89: moving money between accounts, deleting one nothing names, and the account history, on Accounts.
void main() {
  /// A project with a bank account and a custody, arranged further by [arrange], opened as far as its accounts, on a phone keeping what it reads in [store].
  Future<({FakeApi api, String bank, String custody})> openAccounts(WidgetTester tester, {void Function(FakeApi api)? arrange, List<String> permissions = managerAndFinance, MemoryStore? store}) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions);
    api.addMember('user-b', 'B');
    final bank = api.addAccount('project-0', 'حساب المؤسسة', balance: 1000);
    final custody = api.addAccount('project-0', 'كاش مع B', type: 'cashCustody', balance: 200, custodianId: 'user-b', custodianName: 'B');
    arrange?.call(api);
    await openProject(tester, api, store: store);
    await showProjectSetting(tester, HomeScreen.accountsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await scrollAndTap(tester, api, HomeScreen.accountsKey('project-0'));
    return (api: api, bank: bank['id'] as String, custody: custody['id'] as String);
  }

  Future<void> openTransfer(WidgetTester tester, FakeApi api) => act(tester, api, () => tester.tap(find.byKey(AccountsScreen.transferKey)));

  Future<void> chooseInMenu(WidgetTester tester, FakeApi api, String id, Key item) async {
    await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.menuKey(id))));
    await act(tester, api, () => tester.tap(find.byKey(item)));
  }

  group('Transfer', () {
    testWidgets('FR-23: it opens from the bottom bar, From the first account, To the next, and says what From holds now', (tester) async {
      final opened = await openAccounts(tester);

      await openTransfer(tester, opened.api);

      expect(tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.fromKey)).value, opened.bank);
      expect(tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.toKey)).value, opened.custody);
      expect(text(tester, TransferDialog.balanceNowKey), 'en transfers.balanceNow');
    });

    testWidgets("redix-api #107 step 6, R3: a transfer's date offers the project's days alone, from its start to its today, as an entry's (invalidDate)", (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      await act(tester, opened.api, () => tester.tap(find.byKey(TransferDialog.dateKey)));

      final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(picker.firstDate, DateTime(2026, 3, 1), reason: 'the project starts on 1 Mar 2026');
      expect(picker.lastDate, DateUtils.dateOnly(riyadhToday()));
    });

    testWidgets('R14, AC-23.2: To never offers From, so the same account cannot be chosen twice', (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      final offered = tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.toKey)).items!.map((item) => item.value);

      expect(offered, [opened.custody]);
    });

    testWidgets('choosing as From the account To held moves To to another one', (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      await act(tester, opened.api, () => tester.tap(find.byKey(TransferDialog.fromKey)));
      await act(tester, opened.api, () => tester.tap(find.byKey(TransferDialog.choiceKey(TransferDialog.fromKey, opened.custody).label).hitTestable()));

      expect(tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.fromKey)).value, opened.custody);
      expect(tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.toKey)).value, opened.bank);
    });

    testWidgets('AC-23.1, findings row 685: a transfer sends its own id, both accounts, the amount, the day and the notes, closes, and both balances follow at once', (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      await tester.enterText(find.byKey(TransferDialog.amountKey), '٤٠٠');
      await tester.enterText(find.byKey(TransferDialog.notesKey), 'تغذية العهدة');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      final (project, body) = opened.api.sentTransfers.single;
      expect(project, 'project-0');
      expect(body, {'id': body['id'], 'fromAccountId': opened.bank, 'toAccountId': opened.custody, 'amount': 400.0, 'date': body['date'], 'notes': 'تغذية العهدة'});
      expect(body['id'], isNotEmpty);
      expect(find.byKey(TransferDialog.amountKey), findsNothing);
      expect(text(tester, AccountsScreen.balanceKey(opened.bank)), '600.00');
      expect(text(tester, AccountsScreen.balanceKey(opened.custody)), '600.00');
    });

    testWidgets("redix-app #107 R2: the transfer's day opens on the project's today by the server's clock, and the day chosen is sent", (tester) async {
      final opened = await openAccounts(tester, arrange: (api) => api.serverClockBehind = const Duration(days: 2));
      await openTransfer(tester, opened.api);
      await tester.enterText(find.byKey(TransferDialog.amountKey), '400');

      await act(tester, opened.api, () => tester.tap(find.byKey(TransferDialog.dateKey)));
      await act(tester, opened.api, () => tester.tap(find.text('OK')));
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      final riyadh = DateTime.now().toUtc().subtract(const Duration(days: 2)).add(const Duration(hours: 3));
      expect(opened.api.sentTransfers.single.$2['date'], riyadh.toIso8601String().substring(0, 10));
    });

    testWidgets("FR-23, redix-api #107 R2, R8: notes longer than the API's transferNotesMaxLength are refused in the dialog with the API's word, and nothing is sent", (tester) async {
      config.apply({'transferNotesMaxLength': '10'});
      addTearDown(() => config.apply({}));
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      await tester.enterText(find.byKey(TransferDialog.amountKey), '400');
      await tester.enterText(find.byKey(TransferDialog.notesKey), 'تغذية العهدة للموقع');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(opened.api.sentTransfers, isEmpty);
      expect(text(tester, ChangeDialog.messageKey), 'en transfers.invalidNotes');
    });

    testWidgets("FR-23, redix-api #107 R2: an amount of zero or with more than two decimals is refused in the dialog with the API's word, and nothing is sent", (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      for (final amount in ['0', '400.125']) {
        await tester.enterText(find.byKey(TransferDialog.amountKey), amount);
        await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
        expect(text(tester, ChangeDialog.messageKey), 'en transfers.invalidAmount', reason: amount);
      }
      expect(opened.api.sentTransfers, isEmpty);
    });

    testWidgets('an amount that is not a number is refused in the dialog, and nothing is sent', (tester) async {
      final opened = await openAccounts(tester);
      await openTransfer(tester, opened.api);

      await tester.enterText(find.byKey(TransferDialog.amountKey), 'abc');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(opened.api.sentTransfers, isEmpty);
      expect(text(tester, ChangeDialog.messageKey), 'en transfers.invalidAmount');
    });

    testWidgets('R26, AC-23.2: a refusal stays in the dialog in the transfer\'s own words, and nothing moves', (tester) async {
      final opened = await openAccounts(tester);
      opened.api.settingsAnswer = (status: 400, code: 'insufficientBalance');
      await openTransfer(tester, opened.api);

      await tester.enterText(find.byKey(TransferDialog.amountKey), '5000');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(text(tester, ChangeDialog.messageKey), 'en transfers.insufficientBalance');
      await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.cancelKey)));
      expect(text(tester, AccountsScreen.balanceKey(opened.bank)), '1,000.00');
    });

    testWidgets('AC-23.2: a disabled account is offered neither as From nor as To', (tester) async {
      late String old;
      final opened = await openAccounts(tester, arrange: (api) => old = api.addAccount('project-0', 'قديم', isActive: false)['id']! as String);
      await openTransfer(tester, opened.api);

      final from = tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.fromKey)).items!.map((item) => item.value);
      final to = tester.widget<DropdownButton<String>>(find.byKey(TransferDialog.toKey)).items!.map((item) => item.value);

      expect(from, isNot(contains(old)));
      expect(to, isNot(contains(old)));
    });
  });

  group('Delete', () {
    testWidgets('BR-15: an account something names keeps Delete in its menu, gray, saying why', (tester) async {
      late String used;
      final opened = await openAccounts(tester, arrange: (api) => used = api.addAccount('project-0', 'مستخدم', isUsed: true)['id']! as String);

      await act(tester, opened.api, () => tester.tap(find.byKey(AccountsScreen.menuKey(used))));

      expect(tester.widget<PopupMenuItem<VoidCallback>>(find.byKey(AccountsScreen.deleteKey)).enabled, isFalse);
      expect(text(tester, AccountsScreen.deleteKey.subtitle), 'en accounts.accountInUse');
    });

    testWidgets('BR-15: an account nothing names is deleted after the question, and says so', (tester) async {
      final opened = await openAccounts(tester);

      await chooseInMenu(tester, opened.api, opened.custody, AccountsScreen.deleteKey);
      expect(find.byKey(ConfirmDialog.dialogKey), findsOneWidget);
      await act(tester, opened.api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

      expect(opened.api.sentSettingsChanges.last.$1, 'DELETE /projects/project-0/accounts/${opened.custody}');
      expect(find.byKey(AccountsScreen.rowKey(opened.custody)), findsNothing);
      expect(find.byKey(messageKeyOf('accounts.deleted')), findsOneWidget);
    });

    testWidgets('a refused delete says why, and the account stays', (tester) async {
      final opened = await openAccounts(tester);
      opened.api.settingsAnswer = (status: 409, code: 'accountInUse');

      await chooseInMenu(tester, opened.api, opened.custody, AccountsScreen.deleteKey);
      await act(tester, opened.api, () => tester.tap(find.byKey(ConfirmDialog.confirmKey)));

      expect(find.byKey(messageKeyOf('accounts.accountInUse')), findsOneWidget);
      expect(find.byKey(AccountsScreen.rowKey(opened.custody)), findsOneWidget);
    });
  });

  group('History', () {
    Future<FakeApi> openHistory(WidgetTester tester, {void Function(FakeApi api)? arrange, List<String> permissions = managerAndFinance, MemoryStore? store, int numberOfRows = 50}) async {
      final opened = await openAccounts(tester, arrange: (api) {
        api.numberOfRows = numberOfRows;
        arrange?.call(api);
      }, permissions: permissions, store: store);
      await act(tester, opened.api, () => tester.tap(find.byKey(AccountsScreen.historyKey)));
      return opened.api;
    }

    testWidgets('R17: History opens from the top bar for everyone who reads the project, and its lines say what, who and when, newest first', (tester) async {
      final api = await openHistory(tester, permissions: member, arrange: (api) {
        api
          ..addHistoryLine('project-0', 'check', amount: 1200)
          ..addHistoryLine('project-0', 'transfer', by: 'ريم', amount: 500, otherAccount: 'كاش مع B')
          ..addHistoryLine('project-0', 'entryOut', amount: 300);
      });

      expect(api.historyReads.single.queryParameters, {'account': '', 'before': '0'});
      expect(text(tester, AccountHistoryScreen.lineKey(1000).title), 'en history.check');
      expect(text(tester, AccountHistoryScreen.lineKey(999).title), 'en history.transfer');
      expect(text(tester, AccountHistoryScreen.lineKey(999).subtitle), contains('ريم'));
      expect(text(tester, AccountHistoryScreen.lineKey(998).subtitle), startsWith('en history.approvedBy'));
      expect(tester.getTopLeft(find.byKey(AccountHistoryScreen.lineKey(1000))).dy, lessThan(tester.getTopLeft(find.byKey(AccountHistoryScreen.lineKey(999))).dy));
    });

    Future<void> chooseAccount(WidgetTester tester, FakeApi api, Key account) async {
      await openFilters(tester, api);
      await act(tester, api, () => tester.tap(find.byKey(AccountHistoryScreen.accountChoiceKey)));
      await act(tester, api, () => tester.tap(find.byKey(account)));
    }

    testWidgets('R22, redix-app #104: the account chip under the search line reads one account\'s lines and says its name, and All reads every account again', (tester) async {
      late String bankId;
      late String bankName;
      final api = await openHistory(tester, arrange: (api) {
        bankId = api.accounts['project-0']!.first['id']! as String;
        bankName = api.accounts['project-0']!.first['name']! as String;
      });

      await chooseAccount(tester, api, AccountHistoryScreen.accountKey(bankId));
      expect(api.historyReads.last.queryParameters['account'], bankId);
      expect(tester.widget<FilterChip>(find.byKey(AccountHistoryScreen.accountChoiceKey)).selected, isTrue);
      expect(text(tester, AccountHistoryScreen.accountChoiceKey.label), 'en history.account: $bankName');

      await chooseAccount(tester, api, AccountHistoryScreen.allKey);
      expect(api.historyReads.last.queryParameters['account'], '');
      expect(tester.widget<FilterChip>(find.byKey(AccountHistoryScreen.accountChoiceKey)).selected, isFalse);
      expect(text(tester, AccountHistoryScreen.accountChoiceKey.label), 'en history.account: en history.all');
    });

    testWidgets('H10, redix-api #86 R13: the person chip reads one member\'s lines, the filters stay when nothing is found, and everyone reads every line again', (tester) async {
      final api = await openHistory(tester, arrange: (api) => api.addMember('user-sara', 'سارة'));

      await openFilters(tester, api);
      await act(tester, api, () => tester.tap(find.byKey(AccountHistoryScreen.personChoiceKey)));
      await act(tester, api, () => tester.tap(find.byKey(AccountHistoryScreen.personKey('user-sara'))));

      expect(api.historyReads.last.queryParameters['by'], 'user-sara');
      expect(text(tester, AccountHistoryScreen.personChoiceKey.label), 'en history.person: سارة');
      expect(find.byKey(ApiListBody.emptyKey), findsOneWidget);
      expect(find.byKey(AccountHistoryScreen.personChoiceKey), findsOneWidget);
      expect(find.byKey(AccountHistoryScreen.accountChoiceKey), findsOneWidget);

      await act(tester, api, () => tester.tap(find.byKey(AccountHistoryScreen.personChoiceKey)));
      await act(tester, api, () => tester.tap(find.byKey(AccountHistoryScreen.personKey(''))));
      expect(api.historyReads.last.queryParameters.containsKey('by'), isFalse);
    });

    testWidgets('redix-app #104: what is typed is asked of the API in Western digits, only the lines holding it show, and choosing an account keeps it', (tester) async {
      late String bankId;
      final api = await openHistory(tester, arrange: (api) {
        bankId = api.accounts['project-0']!.first['id']! as String;
        api
          ..addHistoryLine('project-0', 'transfer', accountId: bankId, by: 'ريم', amount: 500, otherAccount: 'كاش مع B')
          ..addHistoryLine('project-0', 'entryOut', amount: 300);
      });

      await searchFor(tester, api, 'B');
      expect(find.byKey(AccountHistoryScreen.lineKey(1000)), findsOneWidget);
      expect(find.byKey(AccountHistoryScreen.lineKey(999)), findsNothing);

      await searchFor(tester, api, '٥٠٠');
      await chooseAccount(tester, api, AccountHistoryScreen.accountKey(bankId));
      expect(api.historyReads.last.queryParameters, {'account': bankId, 'before': '0', 'text': '500'});
      expect(find.byKey(AccountHistoryScreen.lineKey(1000)), findsOneWidget);
      expect(find.byKey(AccountHistoryScreen.lineKey(999)), findsNothing);
    });

    testWidgets('redix-app #104, D4: a search does not outlive its screen; History opens again with every line', (tester) async {
      final api = await openHistory(tester, arrange: (api) => api.addHistoryLine('project-0', 'entryOut', amount: 300));

      await searchFor(tester, api, 'B');
      expect(find.byKey(AccountHistoryScreen.lineKey(1000)), findsNothing);
      await act(tester, api, () => tester.pageBack());
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.historyKey)));

      expect(api.historyReads.last.queryParameters.containsKey('text'), isFalse);
      expect(find.byKey(AccountHistoryScreen.lineKey(1000)), findsOneWidget);
    });

    testWidgets('redix-api #97 row 6, #235 R9: a page is full by the person\'s number of rows, so twenty lines at thirty read no next page', (tester) async {
      void twenty(FakeApi api) {
        for (var i = 0; i < 20; i++) {
          api.addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم');
        }
      }

      final api = await openHistory(tester, arrange: twenty, numberOfRows: 30);
      await scrollToEnd(tester, api);

      expect(api.historyReads, hasLength(1));
    });

    testWidgets('R22, redix-api #235 R5: scrolling to the end of a full page reads the page after its last line and adds it below, and nothing once a page is short', (tester) async {
      final api = await openHistory(tester, arrange: (api) {
        for (var i = 0; i < 60; i++) {
          api.addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم');
        }
      });

      await scrollToEnd(tester, api);

      expect(api.historyReads.last.queryParameters['before'], '951');
      await tester.dragUntilVisible(find.byKey(AccountHistoryScreen.lineKey(941)), listRows, const Offset(0, -400));
      expect(find.byKey(AccountHistoryScreen.lineKey(941)), findsOneWidget);
      await scrollToEnd(tester, api);
      expect(api.historyReads, hasLength(2));
    });

    testWidgets('redix-api #235 R9, findings row 735: a history open while the number of rows changes elsewhere is read again at that number, and scrolls on', (tester) async {
      final api = await openHistory(tester, arrange: (api) {
        for (var i = 0; i < 60; i++) {
          api.addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم');
        }
      });

      api.numberOfRows = 20;
      await sendToBackground(tester, api);
      await bringBack(tester, api);
      await scrollToEnd(tester, api);

      expect([for (final read in api.historyReads) read.queryParameters['before']], ['0', '0', '981']);
    });

    testWidgets('findings row 400: reaching the end twice while the next page is read reads it once, and adds its lines once', (tester) async {
      final api = await openHistory(tester, arrange: (api) {
        for (var i = 0; i < 60; i++) {
          api.addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم');
        }
      });
      final reads = api.historyReads.length;

      await act(tester, api, () async {
        final position = tester.state<ScrollableState>(find.descendant(of: listRows, matching: find.byType(Scrollable)).first).position;
        position.jumpTo(position.maxScrollExtent);
        position.jumpTo(position.maxScrollExtent - 1);
      });

      expect(api.historyReads.length, reads + 1);
    });

    /// A phone keeping [line] as the page after the first full page of the history, as a read of it with no network answers.
    Future<MemoryStore> storeKeepingTheSecondPage(Map<String, Object> line) async {
      final store = MemoryStore();
      final secondPage = Uri(path: '/projects/project-0/accounts/history', queryParameters: {'account': '', 'before': '951'}).toString();
      await store.write('copies', secondPage, jsonEncode([line]));
      return store;
    }

    void fillAPageAndMore(FakeApi api) {
      for (var i = 0; i < 60; i++) {
        api.addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم');
      }
    }

    Future<void> scrollWithNoNetwork(WidgetTester tester, FakeApi api) async {
      api.online = false;
      await scrollToEnd(tester, api);
    }

    testWidgets('redix-api #126: a next page an earlier version kept, in a shape this one does not read, says it could not be read when the network is gone, and the lines shown stay', (tester) async {
      final line = {...FakeApi().addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم'), 'id': 950}..remove('custodian');
      final api = await openHistory(tester, arrange: fillAPageAndMore, store: await storeKeepingTheSecondPage(line));

      await scrollWithNoNetwork(tester, api);

      expect(text(tester, ApiListBody.messageKey), 'en history.loadFailed');
      expect(find.byKey(AccountHistoryScreen.lineKey(951)), findsOneWidget);
      expect(find.byKey(AccountHistoryScreen.lineKey(950)), findsNothing);
    });

    testWidgets('redix-api #126: a next page kept in the shape this version reads is added below when the network is gone', (tester) async {
      final line = {...FakeApi().addHistoryLine('project-0', 'accountChanged', nameWas: 'قديم'), 'id': 950};
      final api = await openHistory(tester, arrange: fillAPageAndMore, store: await storeKeepingTheSecondPage(line));

      await scrollWithNoNetwork(tester, api);

      expect(find.byKey(ApiListBody.messageKey), findsNothing);
      await tester.dragUntilVisible(find.byKey(AccountHistoryScreen.lineKey(950)), listRows, const Offset(0, -400));
      expect(find.byKey(AccountHistoryScreen.lineKey(950)), findsOneWidget);
    });

    testWidgets('a history with fewer lines than a page reads no next page', (tester) async {
      final api = await openHistory(tester, arrange: (api) => api.addHistoryLine('project-0', 'accountCreated'));

      await scrollToEnd(tester, api);

      expect(api.historyReads, hasLength(1));
    });
  });

  test('a word fills each of its places, and leaves a word without places as it is', () {
    expect('Transferred {0} from {1} to {2}'.fill(['500.00', 'البنك', 'كاش']), 'Transferred 500.00 from البنك to كاش');
    expect('{0} holds {1}; {2} waits on it, {3} short.'.fill(['كاش', '1,000.00', '1,200.00', '200.00']), 'كاش holds 1,000.00; 1,200.00 waits on it, 200.00 short.');
    expect('Nothing yet.'.fill(['x']), 'Nothing yet.');
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/accounts/account.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/accounts/reconcile_screen.dart';
import 'package:redix/accounts/reconciliation_card.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/ui/bottom_button.dart';

import '../app_harness.dart';


void main() {
  Future<({FakeApi api, FakeCapture capture})> openHome(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة']);
    arrange(api);
    final capture = FakeCapture();
    await openProject(tester, api, capture: capture);
    return (api: api, capture: capture);
  }

  /// Opens Accounts from the home, where the actual balances are since redix-app #89.
  Future<({FakeApi api, FakeCapture capture})> openBalances(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = managerAndFinance}) async {
    final opened = await openHome(tester, arrange, permissions: permissions);
    await showProjectSetting(tester, HomeScreen.accountsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, opened.api, HomeScreen.accountsKey('project-0'));
    return opened;
  }

  String details(WidgetTester tester, String id) => tester.widget<Text>(find.byKey(AccountsScreen.detailsKey(id))).data!;

  /// What the control [key] says when touched and held: why it stands gray, empty while it works (redix-api #208 R7).
  String reasonOf(WidgetTester tester, Key key) => tester.widget<Tooltip>(find.ancestor(of: find.byKey(key), matching: find.byType(Tooltip)).first).message!;

  Map<String, Object> reconciled(double surplus, double total, {List<Map<String, Object>> balances = const [], double unlistedBooks = 0}) => {
    'at': '2026-11-05T10:00:00Z',
    'surplus': surplus,
    'actualTotal': total,
    'difference': total - surplus,
    'unlistedBooks': unlistedBooks,
    'balances': balances,
  };

  Map<String, Object> balanceRow(String id, double books, double actual, {bool wasChecked = true}) => {'accountId': id, 'accountName': id, 'type': 'bank', 'booksBalance': books, 'actualBalance': actual, 'wasChecked': wasChecked};

  testWidgets('AC-N03: the accounts screens fit a phone 360 points wide, in long names', (tester) async {
    const longName = 'حساب جارٍ باسم طويل جداً في بنك من البنوك المحلية في الرياض';
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A السادس في شمال مدينة الرياض بالمملكة', permissions: managerAndFinance, units: ['الفلة']);
    api
      ..addAccount('project-0', longName, balance: 9999999.99)
      ..reconciliationAnswer = reconciled(9999999.99, 8888888.88, balances: [balanceRow(longName, 9999999.99, 8888888.88)]);
    await openProject(tester, api);

    await scrollAndTap(tester, api, HomeScreen.accountsKey('project-0'));
    expect(find.byKey(ReconciliationCard.differenceKey), findsOneWidget);

    await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));
    expect(find.byKey(ReconcileScreen.saveKey, skipOffstage: false), findsOneWidget);
    await act(tester, api, () => tester.pageBack());
    expect(tester.takeException(), isNull);
  });

  group('UC-041', () {
    testWidgets('AC-24.1: the card shows the surplus, the total, and the difference in brackets', (tester) async {
      await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 900.75);
      });

      expect(tester.widget<Text>(find.byKey(ReconciliationCard.surplusKey)).data, '1,000.00');
      expect(tester.widget<Text>(find.byKey(ReconciliationCard.actualTotalKey)).data, '900.75');
      expect(tester.widget<Text>(find.byKey(ReconciliationCard.differenceKey)).data, '(99.25)');
    });

    testWidgets('the owner, 9 Nov 2026: there is no Refresh button, and pulling the actual balances down reads them again', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 900.75);
      });

      api.reconciliationAnswer = reconciled(1000, 950);
      expect(find.byIcon(Icons.refresh), findsNothing);
      await act(tester, api, () => tester.drag(listRows, const Offset(0, 1500)));
      expect(tester.widget<Text>(find.byKey(ReconciliationCard.actualTotalKey)).data, '950.00');

      api.reconciliationAnswer = reconciled(1000, 975);
      await act(tester, api, () => tester.drag(listRows, const Offset(0, 1500)));
      expect(tester.widget<Text>(find.byKey(ReconciliationCard.actualTotalKey)).data, '975.00');
    });

    testWidgets('before any check it says so, and each account shows what it holds with no counted line', (tester) async {
      late String accountId;
      await openBalances(tester, (api) => accountId = api.addAccount('project-0', 'حساب', balance: 500)['id']! as String);

      expect(find.byKey(ReconciliationCard.neverKey), findsOneWidget);
      expect(find.byKey(ReconciliationCard.differenceKey), findsNothing);
      expect(tester.widget<Text>(find.byKey(AccountsScreen.balanceKey(accountId))).data, '500.00');
      expect(details(tester, accountId), isNot(contains('accounts.counted')));
    });

    testWidgets('redix-app #89: each account shows what it holds, and what was counted at the latest check on its line, grouped by type', (tester) async {
      late String bankId;
      late String cashId;
      await openBalances(tester, (api) {
        bankId = api.addAccount('project-0', 'بنك A', balance: 800)['id']! as String;
        cashId = api.addAccount('project-0', 'عهدة الموقع', type: 'cashCustody', balance: 200)['id']! as String;
        api.reconciliationAnswer = reconciled(1000, 900.75, balances: [balanceRow(bankId, 800, 700.75), balanceRow(cashId, 200, 200)]);
      });

      expect(tester.widget<Text>(find.byKey(AccountsScreen.nameKey(bankId))).data, 'بنك A');
      expect(tester.widget<Text>(find.byKey(AccountsScreen.balanceKey(bankId))).data, '800.00');
      expect(details(tester, bankId), 'en accounts.typeBank · en accounts.counted');
      expect(tester.widget<Text>(find.byKey(AccountsScreen.balanceKey(cashId))).data, '200.00');
      expect(details(tester, cashId), startsWith('en accounts.typeCashCustody'));
      expect(find.byKey(AccountsScreen.rowKey(cashId).icon), findsNothing, reason: 'redix-app #110: the line under the name says the type, so no icon repeats it');
      expect(tester.widget<Text>(find.byKey(AccountsScreen.groupKey(AccountType.bank))).data, 'en accounts.banks');
      expect(tester.widget<Text>(find.byKey(AccountsScreen.groupKey(AccountType.cashCustody))).data, 'en accounts.custodies');
      expect(tester.getTopLeft(find.byKey(AccountsScreen.groupKey(AccountType.cashCustody))).dy, greaterThan(tester.getTopLeft(find.byKey(AccountsScreen.rowKey(bankId))).dy));
    });

    testWidgets('findings row 187: an account the latest check did not hold shows no counted line, and its field starts empty', (tester) async {
      late String checkedId;
      late String addedId;
      final (:api, capture: _) = await openBalances(tester, (api) {
        checkedId = api.addAccount('project-0', 'بنك A')['id']! as String;
        addedId = api.addAccount('project-0', 'عهدة جديدة', type: 'cashCustody')['id']! as String;
        api.reconciliationAnswer = reconciled(1000, 700, balances: [balanceRow(checkedId, 1000, 700), balanceRow(addedId, 0, 0, wasChecked: false)]);
      });

      expect(details(tester, checkedId), contains('en accounts.counted'));
      expect(details(tester, addedId), isNot(contains('accounts.counted')));

      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));
      expect(tester.widget<TextField>(find.byKey(ReconcileScreen.balanceKey(addedId))).controller!.text, '');
    });

    testWidgets('typing a balance shows the total and the difference, and saving sends each', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 0, balances: [balanceRow('account-a', 800, 0), balanceRow('account-b', 200, 0)]);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '٧٠٠');
      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-b')), '200.50');
      await tester.pump();

      expect(tester.widget<Text>(find.byKey(ReconcileScreen.differenceKey)).data, contains('(99.50)'));

      await act(tester, api, () => tester.tap(find.byKey(ReconcileScreen.saveKey)));

      final (path, body) = api.sentMoney.single;
      expect(path, '/projects/project-0/reconciliations');
      expect(body['balances'], [
        {'accountId': 'account-a', 'actualBalance': 700.0},
        {'accountId': 'account-b', 'actualBalance': 200.5},
      ]);
    });

    testWidgets('findings row 588: an account left empty, and one the count does not list, count at their books and add nothing to the difference', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1050, 0, balances: [balanceRow('account-a', 800, 0), balanceRow('account-b', 200, 0)], unlistedBooks: 50);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '800');
      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-b')), '');
      await tester.pump();

      expect(tester.widget<Text>(find.byKey(ReconcileScreen.totalKey)).data, contains('1,050.00'));
      expect(tester.widget<Text>(find.byKey(ReconcileScreen.differenceKey)).data, contains('0.00'));
      expect(tester.widget<Text>(find.byKey(ReconcileScreen.differenceKey)).data, isNot(contains('(')));
    });

    testWidgets('findings row 588: an account typed below its books shows the shortfall as the difference, whatever was left empty', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1050, 0, balances: [balanceRow('account-a', 800, 0), balanceRow('account-b', 200, 0)], unlistedBooks: 50);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '700');
      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-b')), '');
      await tester.pump();

      expect(tester.widget<Text>(find.byKey(ReconcileScreen.totalKey)).data, contains('950.00'));
      expect(tester.widget<Text>(find.byKey(ReconcileScreen.differenceKey)).data, contains('(100.00)'));
    });

    testWidgets('redix-api #107 D1: a balance left empty is left out of the count, and with none typed Save stays gray', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 0, balances: [balanceRow('account-a', 800, 0), balanceRow('account-b', 200, 0)]);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '');
      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-b')), '');
      await tester.pump();
      expect(isEnabled(tester, ReconcileScreen.saveKey), isFalse);
      expect(reasonOf(tester, ReconcileScreen.saveKey), 'en reconciliations.nothingCounted', reason: 'findings row 598');

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '700');
      await tester.pump();
      expect(reasonOf(tester, ReconcileScreen.saveKey), '');
      await act(tester, api, () => tester.tap(find.byKey(ReconcileScreen.saveKey)));

      expect(api.sentMoney.single.$2['balances'], [
        {'accountId': 'account-a', 'actualBalance': 700.0},
      ]);
    });

    testWidgets('redix-api #107 R4: a balance that is no number is refused before it is sent, in the words the API says it', (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 0, balances: [balanceRow('account-a', 800, 0)]);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), 'كثير');
      await tester.pump();
      await act(tester, api, () => tester.tap(find.byKey(ReconcileScreen.saveKey)));

      expect(tester.widget<Text>(find.byKey(ReconcileScreen.messageKey)).data, 'en reconciliations.invalidAmount');
      expectErrorAbove(tester, ReconcileScreen.messageKey, ReconcileScreen.balanceKey('account-a'));
      expect(api.sentMoney, isEmpty);
    });

    testWidgets("FR-24, redix-api #107 R2: a balance with more than two decimals is refused before it is sent, in the API's word; one below zero is taken", (tester) async {
      final (:api, capture: _) = await openBalances(tester, (api) {
        api
          ..addAccount('project-0', 'حساب')
          ..reconciliationAnswer = reconciled(1000, 0, balances: [balanceRow('account-a', 800, 0)]);
      });
      await act(tester, api, () => tester.tap(find.byKey(AccountsScreen.updateKey)));

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '700.125');
      await tester.pump();
      await act(tester, api, () => tester.tap(find.byKey(ReconcileScreen.saveKey)));
      expect(tester.widget<Text>(find.byKey(ReconcileScreen.messageKey)).data, 'en reconciliations.invalidAmount');
      expect(api.sentMoney, isEmpty);

      await tester.enterText(find.byKey(ReconcileScreen.balanceKey('account-a')), '-50');
      await tester.pump();
      await act(tester, api, () => tester.tap(find.byKey(ReconcileScreen.saveKey)));
      expect(api.sentMoney.single.$2['balances'], [
        {'accountId': 'account-a', 'actualBalance': -50.0},
      ]);
    });

    testWidgets('only whoever holds transferMoney transfers and reconcileAccounts enters balances: both bottom buttons are grayed for anyone else, and everyone sees the card', (tester) async {
      await openBalances(tester, (api) => api..addAccount('project-0', 'حساب')..addAccount('project-0', 'كاش'), permissions: field);

      expect(find.byKey(ReconciliationCard.neverKey), findsOneWidget);
      expect(isEnabled(tester, AccountsScreen.updateKey), isFalse);
      expect(isEnabled(tester, AccountsScreen.transferKey), isFalse);
    });

    testWidgets('redix-app #89 R1: Accounts holds the actual balances: the card on top, Transfer and تحديث side by side in its one bottom bar, and the home has no Actual balances button', (tester) async {
      await openBalances(tester, (api) => api..addAccount('project-0', 'حساب')..addAccount('project-0', 'كاش'));

      expect(find.byKey(ReconciliationCard.cardKey), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(AccountsScreen.updateKey.label)).data, 'en accounts.reconcile');
      expect(tester.widget<Text>(find.byKey(AccountsScreen.transferKey.label)).data, 'en transfers.button');
      final bar = find.byKey(BottomButton.barKey);
      expect(find.descendant(of: bar, matching: find.byKey(AccountsScreen.updateKey)), findsOneWidget);
      expect(find.descendant(of: bar, matching: find.byKey(AccountsScreen.transferKey)), findsOneWidget);
      expect(isEnabled(tester, AccountsScreen.transferKey), isTrue);
    });

    testWidgets('redix-app #89: with one active account there is nothing to transfer to, so Transfer is grayed', (tester) async {
      await openBalances(tester, (api) => api..addAccount('project-0', 'حساب')..addAccount('project-0', 'قديم', isActive: false));

      expect(isEnabled(tester, AccountsScreen.transferKey), isFalse);
      expect(reasonOf(tester, AccountsScreen.transferKey), 'en transfers.needsTwoAccounts');
      expect(isEnabled(tester, AccountsScreen.updateKey), isTrue);
    });

    testWidgets('findings row 598: with two active accounts Transfer works and says nothing', (tester) async {
      await openBalances(tester, (api) => api..addAccount('project-0', 'حساب')..addAccount('project-0', 'كاش'));
      expect(isEnabled(tester, AccountsScreen.transferKey), isTrue);
      expect(reasonOf(tester, AccountsScreen.transferKey), '');
    });

    testWidgets('findings row 598: without transferMoney, Transfer gives its permission as the reason before the accounts', (tester) async {
      await openBalances(tester, (api) => api.addAccount('project-0', 'حساب'), permissions: field);
      expect(isEnabled(tester, AccountsScreen.transferKey), isFalse);
      expect(reasonOf(tester, AccountsScreen.transferKey), 'en permissions.needs «en permissions.transferMoney»');
    });
  });
}

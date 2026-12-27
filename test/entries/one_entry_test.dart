// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/sharing/share_screen.dart';
import 'package:redix/structure/category.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';
import 'package:redix/ui/messages.dart';

/// One entry for every table (redix-api #110): a revenue item's tables, those of رأس المال among them (redix-api #193, R33), are picked from Add entry's table list, for whoever records revenue, and entered in the same form
/// as an expense, sent through the same route, as a draft or for approval, kept on the phone without a network, and fixed after a rejection.
void main() {
  PickedFile picture() => PickedFile('receipt.png', '', Uint8List.fromList(onePixelPng));

  /// A project with an expense item, a revenue item, a partner's table of رأس المال and an account, opened as far as Add entry.
  Future<({FakeApi api, FakeCapture capture, String refund, String capital, String account})> openAddEntry(WidgetTester tester, {List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة']);
    api.addItem(api.addCategory('project-0', 'التشطيب'), 'البلاط');
    final refund = api.addItem(api.addCategory('project-0', 'الإيرادات', side: Side.revenue), 'استرداد الضريبة', side: Side.revenue);
    final capital = api.addCapital('project-0', ['شريك أ']);
    final account = api.addAccount('project-0', 'حساب المؤسسة');
    final capture = FakeCapture();
    await openProject(tester, api, capture: capture);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));
    return (api: api, capture: capture, refund: FakeApi.firstTableOf(refund), capital: FakeApi.tableIdsOf(capital).last, account: account['id']! as String);
  }

  /// The item named [name] in the project.
  Map<String, Object> itemNamed(FakeApi api, String name) => api.categories['project-0']!.expand((line) => line['items']! as List<Map<String, Object>>).singleWhere((item) => item['name'] == name);

  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  group('the table list', () {
    testWidgets('R3, R5, R13, redix-api #193 R33: Finance finds the revenue items, and رأس المال as one of them, its partner\'s table under it', (tester) async {
      final (:api, capture: _, :refund, :capital, account: _) = await openAddEntry(tester);

      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));

      expect(text(tester, TablePicker.optionKey(refund).title), 'استرداد الضريبة');
      expect(text(tester, TablePicker.itemKey(itemNamed(api, 'رأس المال')['id']! as String).title), 'en items.capital');
      expect(text(tester, TablePicker.optionKey(capital).title), 'شريك أ');
    });

    testWidgets('redix-api #226 G2, findings rows 659 and 662: رأس المال shows as the API names it in the person\'s language, in the list, the search and the field', (tester) async {
      final (:api, capture: _, :refund, :capital, account: _) = await openAddEntry(tester);
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));

      await tester.enterText(find.byKey(TablePicker.searchKey), 'items.capital');
      await tester.pumpAndSettle();

      expect(find.byKey(TablePicker.optionKey(capital)), findsOneWidget);
      expect(find.byKey(TablePicker.optionKey(refund)), findsNothing);
      await act(tester, api, () => tester.tap(find.byKey(TablePicker.optionKey(capital))));
      expect(text(tester, AddEntryScreen.tableKey.field.label), 'شريك أ (en items.capital)');
    });

    testWidgets('redix-api #109 (the owner, 8 Nov 2026: "راس المال" found nothing): the search finds an item by its name in either spelling, with its tables under it', (tester) async {
      final (:api, capture: _, :refund, :capital, account: _) = await openAddEntry(tester);
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));

      await tester.enterText(find.byKey(TablePicker.searchKey), 'استرداد الضريبه');
      await tester.pumpAndSettle();

      expect(find.byKey(TablePicker.optionKey(refund)), findsOneWidget);
      expect(find.byKey(TablePicker.optionKey(capital)), findsNothing);
      expect(find.byKey(TablePicker.noMatchKey), findsNothing);
    });

    testWidgets('R9: someone who moves no money finds no revenue item, رأس المال among them', (tester) async {
      final (:api, capture: _, :refund, :capital, account: _) = await openAddEntry(tester, permissions: field);

      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.tableKey)));

      expect(find.byKey(TablePicker.optionKey(refund)), findsNothing);
      expect(find.byKey(TablePicker.optionKey(capital)), findsNothing);
    });
  });

  group('a table of رأس المال', () {
    testWidgets('R8: a contribution with its receipt is sent for approval through the one route, asking no payment method, and says so', (tester) async {
      final (:api, :capture, refund: _, :capital, :account) = await openAddEntry(tester);
      capture.files = picture();
      await pickTable(tester, api, capital);

      expect(find.byKey(AddEntryScreen.movementKey), findsOneWidget);
      expect(find.byKey(AddEntryScreen.supplierKey), findsNothing);
      expect(find.byKey(PaymentMethodField.choiceKey), findsNothing);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '1000');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.filesKey)));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      final body = api.sentEntries.single;
      expect(api.sentEntryPaths.single, '/projects/project-0/entries');
      expect((body['itemId'], body['tableId'], body.containsKey('isWithdrawal'), body['amount'], body['accountId'], body['submit']), (itemNamed(api, 'رأس المال')['id'], capital, false, 1000.0, account, true));
      expect((body.containsKey('paymentMethodId'), body.containsKey('supplierId')), (false, false));
      expect(body['attachmentId'], isNotNull);
      expect(text(tester, messageKeyOf('expenses.sent').label), 'en expenses.sent');
      expect(find.byKey(AddEntryScreen.sendKey), findsNothing);
    });

    testWidgets('redix-app #83 R1: once sent, the message offers Share, which hands the entry the API now lists to the share sheet', (tester) async {
      final (:api, :capture, refund: _, :capital, :account) = await openAddEntry(tester);
      capture.files = picture();
      await pickTable(tester, api, capital);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '1000');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.filesKey)));

      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));
      final id = api.sentEntries.single['id']! as String;
      api.addEntry(id: id, kind: 'partnersEquity', tableName: 'شريك أ (رأس المال)', amount: 1000);
      await act(tester, api, () => tester.tap(find.byKey(messageKeyOf('expenses.sent').icon)));

      final lines = capture.sharedTexts.single.split('\n');
      expect((lines.first, lines[1], lines.last), ('en categories.sidePartnersEquity · مشروع A', 'en entryShare.item: شريك أ (رأس المال)', 'https://redix.test/projects/project-0/entries/$id/open'));
    });

    testWidgets('R7, redix-api findings row 517 R3: «سحب مبلغ» of «نوع الحركة» makes it a withdrawal', (tester) async {
      final (:api, :capture, refund: _, :capital, :account) = await openAddEntry(tester);
      capture.files = picture();
      await pickTable(tester, api, capital);

      await chooseMovement(tester, api, MovementType.minus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '300');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.filesKey)));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      expect((api.sentEntries.single['movement'], api.sentEntries.single['amount']), ('minus', 300));
    });

    testWidgets('the owner, 8 Nov 2026: a contribution is one amount and is sent as it is, its receipt optional like every entry\'s, with no cash switch and no second amount', (tester) async {
      final (:api, capture: _, refund: _, :capital, :account) = await openAddEntry(tester);
      await pickTable(tester, api, capital);

      expect(find.byType(SwitchListTile), findsNothing, reason: 'no "paid in cash"; سحب is a choice of «نوع الحركة» since redix-api #129 R7');
      expect(find.byKey(AddEntryScreen.movementKey), findsOneWidget);
      expect(find.byKey(AddEntryScreen.amountKey), findsOneWidget);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '1000');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      final body = api.sentEntries.single;
      expect((body['amount'], body.containsKey('attachmentId'), body.containsKey('cashReason')), (1000.0, false, false));
      expect(text(tester, messageKeyOf('expenses.sent').label), 'en expenses.sent');
    });

    testWidgets('the owner, 8 Nov 2026, findings row 518: Add entry never opens the camera by itself, and the file stands where its column stands, under the amount', (tester) async {
      final (:api, :capture, refund: _, :capital, account: _) = await openAddEntry(tester);
      expect(find.byKey(AddEntryScreen.cameraKey), findsNothing);

      await pickTable(tester, api, capital);
      expect(capture.cameraOpened, 0);
      capture.camera = picture();
      await tapVisible(tester, api, AddEntryScreen.cameraKey);

      expect(capture.cameraOpened, 1);
      expect(tester.getTopLeft(find.byKey(AddEntryScreen.cameraKey)).dy > tester.getTopLeft(find.byKey(AddEntryScreen.amountKey)).dy, isTrue);
    });
  });

  group('a revenue item', () {
    testWidgets('R3, redix-api #211 R11: revenue is sent for approval on its item and table, its movement type asked where its table asks it', (tester) async {
      final (:api, capture: _, :refund, capital: _, :account) = await openAddEntry(tester);
      await pickTable(tester, api, refund);

      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '140');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      final body = api.sentEntries.single;
      expect(api.sentEntryPaths.single, '/projects/project-0/entries');
      expect((body['tableId'], body['amount'], body['accountId'], body.containsKey('isWithdrawal'), body.containsKey('paymentMethodId')), (refund, 140.0, account, false, false));
      expect(body['itemId'], isNotEmpty);
      expect(find.byKey(AddEntryScreen.supplierKey), findsNothing);
      expect(text(tester, messageKeyOf('expenses.sent').label), 'en expenses.sent');
    });

    testWidgets("redix-api #107 R2: revenue below zero is refused here with the API's word, and nothing is sent", (tester) async {
      final (:api, capture: _, :refund, capital: _, :account) = await openAddEntry(tester);
      await pickTable(tester, api, refund);

      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '-140');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      expect(api.sentEntries, isEmpty);
      expect(text(tester, AddEntryScreen.messageKey), 'en expenses.invalidAmount');
    });

    testWidgets('R10: an amount that is no number stops it before it is sent, and nothing is lost', (tester) async {
      final (:api, capture: _, :refund, capital: _, account: _) = await openAddEntry(tester);
      await pickTable(tester, api, refund);

      await tester.enterText(find.byKey(AddEntryScreen.amountKey), 'كثير');
      await tester.enterText(find.byKey(AddEntryScreen.descriptionKey), 'استرداد الربع الثالث');
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      expect(api.sentEntries, isEmpty);
      expect(text(tester, AddEntryScreen.messageKey), 'en expenses.invalidAmount');
      expect(tester.widget<TextField>(find.byKey(AddEntryScreen.descriptionKey)).controller!.text, 'استرداد الربع الثالث');
    });

    testWidgets('R8, D6 (the owner, 9 Nov 2026, reversing redix-api #101 D9): revenue is saved as a draft, as an expense is', (tester) async {
      final (:api, capture: _, :refund, capital: _, :account) = await openAddEntry(tester);
      await pickTable(tester, api, refund);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '140');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));

      await tester.ensureVisible(find.byKey(AddEntryScreen.draftKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.draftKey)));

      expect(api.sentEntries.single['submit'], isFalse);
      expect(text(tester, messageKeyOf('expenses.saved').label), 'en expenses.saved');
    });

    testWidgets('R8, D12: without a network money into رأس المال is kept on the phone, as an expense is', (tester) async {
      final (:api, capture: _, refund: _, :capital, :account) = await openAddEntry(tester);
      await pickTable(tester, api, capital);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '1000');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      api.online = false;

      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      expect(text(tester, messageKeyOf('expenses.keptOnPhone').label), 'en expenses.keptOnPhone');
      expect(find.byKey(HomeScreen.waitingKey('project-0')), findsOneWidget);
    });
  });

  group('the screens that lost their buttons', () {
    testWidgets('No Revenue screen: the home has no Revenue, and القيود lists revenue and partners\' equity by their table, and its sheet when that is called something else', (tester) async {
      final (:api, capture: _, refund: _, capital: _, account: _) = await openAddEntry(tester);
      api
        ..addEntry(kind: 'revenue', status: 'approved', tableName: 'استرجاع ضرائب', amount: 140)
        ..addEntry(kind: 'partnersEquity', status: 'pendingApproval', tableName: 'شريك أ (رأس المال)', amount: -300);
      await act(tester, api, () => tester.pageBack());
      await act(tester, api, () => tester.drag(listRows, const Offset(0, 1500)));

      expect(text(tester, EntriesScreen.rowKey('entry-0').title), 'استرجاع ضرائب');
      expect(text(tester, EntriesScreen.detailsKey('entry-0')), startsWith('en entries.numberOf 1 · en categories.sideRevenue'), reason: 'redix-api #128, D5: the number leads the details line');
      expect(text(tester, EntriesScreen.rowKey('entry-1').title), 'شريك أ (رأس المال)');
      expect(text(tester, EntriesScreen.detailsKey('entry-1')), startsWith('en entries.numberOf 2 · en categories.sidePartnersEquity'));
    });

    testWidgets('R14, redix-api #119: an approved revenue entry\'s sheet offers no Edit, and حذف gray without the removal; a rejected one offers Fix, as an expense\'s does', (tester) async {
      final (:api, capture: _, refund: _, capital: _, account: _) = await openAddEntry(tester);
      api
        ..addEntry(kind: 'revenue', status: 'approved', tableName: 'استرجاع ضرائب', amount: 140)
        ..addEntry(kind: 'revenue', status: 'rejected', tableName: 'استرجاع ضرائب', amount: 90, rejectionReason: 'المبلغ خطأ');
      await act(tester, api, () => tester.pageBack());
      await act(tester, api, () => tester.drag(listRows, const Offset(0, 1500)));

      await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0'))));
      expect(isEnabled(tester, AddEntryScreen.removeKey), isFalse);
      expect(isEnabled(tester, AddEntryScreen.changeKey), isFalse);
      await act(tester, api, () => tester.pageBack());

      await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-1'))));
      expect(text(tester, AddEntryScreen.changeKey.label), 'en entries.fix');
    });

    testWidgets('R12: a shared file offers New entry, and goes with a table of رأس المال picked in Add entry', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة']);
      final capital = FakeApi.tableIdsOf(api.addCapital('project-0', ['شريك أ'])).last;
      final account = api.addAccount('project-0', 'حساب المؤسسة')['id']! as String;
      final capture = FakeCapture();
      await pumpRedix(tester, api, stored: {'session': keptSession}, capture: capture);
      capture.share(picture());
      await act(tester, api, () async {});

      await tester.ensureVisible(find.byKey(ShareScreen.newEntryKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(ShareScreen.newEntryKey)));
      await pickTable(tester, api, capital);
      await chooseMovement(tester, api, MovementType.plus);
      await tester.enterText(find.byKey(AddEntryScreen.amountKey), '1000');
      await act(tester, api, () => tester.tap(find.byKey(AccountField.accountKey(account))));
      await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

      expect(capture.cameraOpened, 0);
      expect(api.sentEntries.single['attachmentId'], isNotNull);
    });
  });

  testWidgets('R14: rejected money of رأس المال opens in Add entry in its table, with what it held, and is sent again to its own entry', (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة']);
    final capital = FakeApi.tableIdsOf(api.addCapital('project-0', ['شريك أ'])).last;
    final account = api.addAccount('project-0', 'حساب المؤسسة')['id']! as String;
    api
      ..addEntry(kind: 'partnersEquity', status: 'rejected', rejectionReason: 'أرفق الإيصال', tableName: 'شريك أ (رأس المال)', amount: -300)
      ..entryDetails['entry-0'] = {
        'tableId': capital,
        'entry': {'id': 'entry-0', 'kind': 'partnersEquity', 'status': 'rejected', 'entryDate': '2026-11-05', 'amount': -300, 'movement': 'minus', 'accountId': account, 'description': 'سحب', 'columnValues': '{}'},
        'isOutsideContract': false,
        'attachments': const <Object>[],
      };
    await openProject(tester, api);
    await tester.ensureVisible(find.byKey(HomeScreen.searchEntriesKey('project-0')));
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0'))));

    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.changeKey)));

    expect(tester.widget<TablePicker>(find.byKey(AddEntryScreen.tableKey)).chosen.id, capital);
    expect(tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryScreen.movementKey)).groupValue, MovementType.minus);
    await tester.ensureVisible(find.byKey(AddEntryScreen.sendKey));
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(find.byKey(AddEntryScreen.sendKey)));

    expect(api.sentEntryPaths.single, 'PUT /projects/project-0/entries/entry-0');
    final body = api.sentEntries.single;
    expect((body['tableId'], body['movement'], body['amount'], body['accountId'], body['description'], body['submit']), (capital, 'minus', 300, account, 'سحب', true));
  });
}

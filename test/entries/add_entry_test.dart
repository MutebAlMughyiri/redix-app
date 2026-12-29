// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/expenses/account_field.dart';
import 'package:redix/expenses/payment_method_field.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/offline/outbox.dart';
import 'package:redix/entries/table_picker.dart';
import 'package:redix/suppliers/supplier_picker.dart';
import 'package:redix/suppliers/suppliers_screen.dart';
import 'package:redix/ui/change_dialog.dart';

import 'package:redix/entries/movement_type.dart';

import '../app_harness.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';

void main() {
  /// A project with an item, a supplier, a supplier with no number, a payment method, and an account the signed-in user holds and one they do not, opened as far as a new expense;
  /// [arrange] adds to the API first, given where the columns the item's tables tick are, since Add entry reads the project's columns as it opens.
  Future<({FakeApi api, FakeCapture capture, String item, String otherItem, String supplier, String cash, String method, String custody, String bank})> openExpense(
    WidgetTester tester, {
    List<String> permissions = field,
    List<String> units = const ['الفلة الغربية'],
    PickedFile? camera,
    void Function(FakeApi api, String itemColumns)? arrange,
  }) async {
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: units);
    final category = api.addCategory('project-0', 'التشطيب');
    final item = api.addItem(category, 'البلاط', tables: ['مواد']);
    final otherItem = api.addItem(category, 'الجبس');
    for (final added in [item, otherItem]) {
      final path = FakeApi.columnsPathOf('project-0', added['id']! as String);
      api
        ..addColumn(path, 'سعر الوحدة', key: 'unitPrice', holds: 'money')
        ..addColumn(path, 'العدد', key: 'quantity', holds: 'number');
    }
    final supplier = api.addSupplier('project-0', 'شركة النخيل', vatNumber: '300000000000003');
    final cash = api.addSupplier('project-0', 'مورد نقدي عام');
    final method = api.addPaymentMethod('project-0', 'شبكة');
    api.addPaymentMethod('project-0', 'معطّلة', isActive: false);
    final custody = api.addAccount('project-0', 'عهدتي', type: 'cashCustody', isMine: true);
    final bank = api.addAccount('project-0', 'حساب المؤسسة');
    arrange?.call(api, FakeApi.columnsPathOf('project-0', item['id']! as String));
    final capture = FakeCapture()..camera = camera ?? PickedFile.none();
    await openProject(tester, api, capture: capture);
    await tester.ensureVisible(find.byKey(HomeScreen.addEntryKey('project-0')));
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));
    if (camera != null) {
      await pickTable(tester, api, FakeApi.firstTableOf(item));
      await tester.ensureVisible(find.byKey(AddEntryKeys.cameraKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.cameraKey)));
    }
    return (
      api: api,
      capture: capture,
      item: item['id']! as String,
      otherItem: otherItem['id']! as String,
      supplier: supplier['id']! as String,
      cash: cash['id']! as String,
      method: method['id']! as String,
      custody: custody['id']! as String,
      bank: bank['id']! as String,
    );
  }

  /// Has the active payment method pay from the account named [name] alone (redix-app #109).
  void payOnlyFrom(FakeApi api, String name) =>
      api.paymentMethods['project-0']!.first['accountIds'] = [api.accounts['project-0']!.singleWhere((account) => account['name'] == name)['id']! as String];

  Future<void> type(WidgetTester tester, Key key, String text) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(key), text);
    await tester.pumpAndSettle();
  }

  String shown(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  Future<void> pickSupplier(WidgetTester tester, FakeApi api, String id) async {
    await tapVisible(tester, api, AddEntryKeys.supplierKey);
    await act(tester, api, () => tester.tap(find.byKey(SupplierPicker.rowKey(id))));
  }

  /// Chooses the first table of the item [id], the one named as it.
  Future<void> pickItem(WidgetTester tester, FakeApi api, String id) async {
    final item = api.categories['project-0']!.expand((category) => category['items']! as List<Map<String, Object>>).singleWhere((item) => item['id'] == id);
    await pickTable(tester, api, FakeApi.firstTableOf(item));
  }

  /// The tables of the item [id]: the one named as it first, then each other.
  List<String> tableIdsOf(FakeApi api, String id) => [
    for (final table in api.categories['project-0']!.expand((category) => category['items']! as List<Map<String, Object>>).singleWhere((item) => item['id'] == id)['tables']! as List<Map<String, Object>>)
      table['id']! as String,
  ];

  String chosenTable(WidgetTester tester) => tester.widget<Text>(find.byKey(AddEntryKeys.tableKey.field.label)).data!;

  /// Fills everything an expense needs, for a test whose subject is something else.
  Future<void> fill(WidgetTester tester, ({FakeApi api, FakeCapture capture, String item, String otherItem, String supplier, String cash, String method, String custody, String bank}) opened) async {
    await pickItem(tester, opened.api, opened.item);
    await pickSupplier(tester, opened.api, opened.supplier);
    await chooseMovement(tester, opened.api, MovementType.plus);
    await type(tester, AddEntryKeys.amountKey, '6000');
    await tapVisible(tester, opened.api, PaymentMethodField.paymentMethodKey(opened.method));
  }

  testWidgets('what a person types in Arabic digits counts', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await type(tester, AddEntryKeys.amountKey, '٦٠٠٠');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single['amount'], 6000);
  });

  testWidgets("redix-app #107 R2, D2: the date starts at the project's today by the server's clock, whatever the phone's says", (tester) async {
    final opened = await openExpense(tester, arrange: (api, _) => api.serverClockBehind = const Duration(days: 2));
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single['date'], apiDate(riyadhToday(behind: const Duration(days: 2))));
  });

  testWidgets("redix-api #107 step 6, BR-12: the date offers the project's days alone, from its start to its today by the server's clock (invalidDate)", (tester) async {
    final opened = await openExpense(tester, arrange: (api, _) => api.serverClockBehind = const Duration(days: 2));

    await pickItem(tester, opened.api, opened.item);
    await tapVisible(tester, opened.api, AddEntryKeys.dateKey);

    final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(picker.firstDate, DateTime(2026, 3, 1), reason: 'the project starts on 1 Mar 2026');
    expect(picker.lastDate, DateUtils.dateOnly(riyadhToday(behind: const Duration(days: 2))));
  });

  testWidgets('saving a draft sends what was typed and chosen, never a figure, with an id made on the phone', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    await type(tester, AddEntryKeys.descriptionKey, 'مواد لياسة · ملاحظة');

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final body = opened.api.sentEntries.single;
    expect(body['itemId'], opened.item);
    expect(body['supplierId'], opened.supplier);
    expect(body['date'], apiDate(riyadhToday()));
    expect(body['description'], 'مواد لياسة · ملاحظة');
    expect(body.containsKey('product'), isFalse);
    expect(body.containsKey('notes'), isFalse);
    expect(body['amount'], 6000);
    for (final gone in ['invoiceNumber', 'invoiceDate', 'amountIncludesVat', 'isNotTaxable', 'discount', 'withoutInvoiceReason']) {
      expect(body.containsKey(gone), isFalse);
    }
    expect(body['accountId'], opened.custody);
    expect(body['paymentMethodId'], opened.method);
    expect(body['submit'], isFalse);
    expect(body['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    for (final figure in ['vat', 'total', 'amountAfterDiscount', 'amountBeforeDiscount']) {
      expect(body.containsKey(figure), isFalse);
    }
    expect(shown(tester, messageKeyOf('expenses.saved').label), 'en expenses.saved');
    expect(find.byKey(AddEntryKeys.sendKey), findsNothing);
  });

  testWidgets('FR-09: sending keeps the invoice first and names it', (tester) async {
    final opened = await openExpense(tester, camera: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(opened.api.sentAttachments.single, contains('invoice.png'));
    expect(opened.api.sentEntries.single['attachmentId'], startsWith('attachment-'));
    expect(opened.api.sentEntries.single['submit'], isTrue);
    expect(shown(tester, messageKeyOf('expenses.sent').label), 'en expenses.sent');
  });

  testWidgets('a refusal stays on the screen with what was typed, and trying again sends the file once and the same id', (tester) async {
    final opened = await openExpense(tester, camera: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
    await fill(tester, opened);
    opened.api.entryAnswer = (status: 400, body: const {'code': 'invalidDate'});

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidDate');
    expectErrorAbove(tester, AddEntryKeys.messageKey, AddEntryKeys.amountKey);
    expect(tester.widget<TextField>(find.byKey(AddEntryKeys.amountKey)).controller!.text, '6000');

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(opened.api.sentAttachments, hasLength(1));
    expect(opened.api.sentEntries[1]['id'], opened.api.sentEntries[0]['id']);
    expect(opened.api.sentEntries[1]['attachmentId'], opened.api.sentEntries[0]['attachmentId']);
  });

  testWidgets('a picture taken again is kept again', (tester) async {
    final picture = PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng));
    final opened = await openExpense(tester, camera: picture);
    await fill(tester, opened);
    opened.api.entryAnswer = (status: 400, body: const {'code': 'invalidDate'});
    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    await tapVisible(tester, opened.api, AddEntryKeys.cameraKey);
    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(opened.api.sentAttachments, hasLength(2));
  });

  testWidgets('a file the API refuses says why, and the expense is not sent', (tester) async {
    final opened = await openExpense(tester, camera: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
    await fill(tester, opened);
    opened.api.attachmentAnswer = (status: 400, code: 'imageTooLarge');

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en attachments.imageTooLarge');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('what is not a number is refused here, and nothing is sent', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    await type(tester, AddEntryKeys.amountKey, 'كثير');

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidAmount');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('NFR-07: without a network the expense is kept on the phone, and the screen says so', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    opened.api.online = false;

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(shown(tester, messageKeyOf('expenses.keptOnPhone').label), 'en expenses.keptOnPhone');
    expect(find.byKey(messageKeyOf('expenses.keptOnPhone').icon), findsNothing, reason: 'redix-app #83: nothing the API has not kept is shared');
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsOneWidget);
  });

  testWidgets('the owner, 29 Dec 2026: an expense the server answered with an answer that cannot be read says so, and is not kept on the phone to be sent again', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    opened.api.unreadable.add('/projects/project-0/entries');

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en common.answerNotRead');
    expect(find.byKey(messageKeyOf('expenses.keptOnPhone').label), findsNothing);
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
  });

  testWidgets("findings row 417: an expense kept with no network goes with the moment it was typed, by the server's clock, for the API to enter it at", (tester) async {
    final opened = await openExpense(tester, arrange: (api, _) => api.serverClockBehind = const Duration(hours: 5));
    await fill(tester, opened);
    opened.api.online = false;
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    final typedAt = opened.api.serverNow;

    opened.api.online = true;
    await act(tester, opened.api, () => tester.pump(Outbox.tryEvery));

    final enteredAt = DateTime.parse(opened.api.sentEntries.single['enteredAt'] as String);
    expect(enteredAt.isUtc, isTrue);
    expect(enteredAt.difference(typedAt).inSeconds.abs(), lessThan(5), reason: "the server's clock, five hours behind the phone's");
  });

  testWidgets('findings row 417: an expense sent as it was typed carries no moment, the API entering it when it arrives', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single.containsKey('enteredAt'), isFalse);
  });

  testWidgets('redix-app #83 R1: the message offering Share goes away by itself like any message, never covering the next screen\'s button', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);
    expect(find.byKey(messageKeyOf('expenses.sent').icon), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.byKey(messageKeyOf('expenses.sent')), findsNothing);
  });

  testWidgets('redix-app #83 R1: once sent, the message offers Share, which hands the entry the API now lists to the share sheet', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);
    final entryId = opened.api.sentEntries.single['id']! as String;
    opened.api.addEntry(id: entryId, tableName: 'البلاط', amount: 6000);
    await act(tester, opened.api, () => tester.tap(find.byKey(messageKeyOf('expenses.sent').icon)));

    final lines = opened.capture.sharedTexts.single.split('\n');
    expect((lines.first, lines[1], lines.last), ('en entries.purchases · مشروع A', 'en entryShare.item: البلاط', 'https://redix.test/projects/project-0/entries/$entryId/open'));
  });

  testWidgets('findings row 207: a sent entry has the home read its entries once, on coming back, and Share still finds it', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    final readsBefore = opened.api.entryReads.length;

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);
    final entryId = opened.api.sentEntries.single['id']! as String;
    opened.api.addEntry(id: entryId, tableName: 'البلاط', amount: 6000);
    await act(tester, opened.api, () => tester.tap(find.byKey(messageKeyOf('expenses.sent').icon)));

    expect(opened.api.entryReads.sublist(readsBefore), hasLength(1));
    expect(opened.capture.sharedTexts.single.split('\n')[1], 'en entryShare.item: البلاط');
  });

  testWidgets('AC-16.1: five expenses with their photos, entered with no network, all go within a minute of it returning', (tester) async {
    final opened = await openExpense(tester, camera: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
    for (var entered = 1; entered <= 5; entered++) {
      await fill(tester, opened);
      opened.api.online = false;
      await tapVisible(tester, opened.api, AddEntryKeys.cameraKey);
      await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
      expect(shown(tester, HomeScreen.waitingKey('project-0').title), 'en offline.title · $entered');
      if (entered < 5) {
        await tester.ensureVisible(find.byKey(HomeScreen.addEntryKey('project-0')));
        await act(tester, opened.api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));
      }
    }

    opened.api.online = true;
    await act(tester, opened.api, () => tester.pump(Outbox.tryEvery));

    expect(opened.api.sentEntries, hasLength(5));
    expect(opened.api.sentAttachments, hasLength(5));
    expect(opened.api.sentEntries.map((body) => body['id']).toSet(), hasLength(5));
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
  });

  testWidgets('AC-16.3: an upload cut after its file went keeps the file\'s id, and sends the entry once', (tester) async {
    final opened = await openExpense(tester, camera: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
    await fill(tester, opened);
    opened.api.online = false;
    await tapVisible(tester, opened.api, AddEntryKeys.cameraKey);
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    opened.api
      ..online = true
      ..entryAnswer = (status: 503, body: const <String, dynamic>{});
    await act(tester, opened.api, () => tester.pump(Outbox.tryEvery));
    expect(opened.api.sentAttachments, hasLength(1));
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsOneWidget);

    opened.api.entryAnswer = (status: 201, body: const <String, dynamic>{});
    await act(tester, opened.api, () => tester.pump(Outbox.tryEvery));

    expect(opened.api.sentAttachments, hasLength(1));
    expect(opened.api.sentEntries.last['attachmentId'], startsWith('attachment-'));
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
  });

  testWidgets('AC-41.1, redix-api #107 R2: a required custom column is marked and asked only in its item; sent empty it is refused on the phone, its field marked, and nothing is sent', (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.addColumn(itemColumns, 'custom.area', holds: 'number', isRequired: true));

    await pickItem(tester, opened.api, opened.otherItem);
    expect(find.byKey(AddEntryKeys.columnKey('custom.area')), findsNothing);

    await pickItem(tester, opened.api, opened.item);
    expect(find.descendant(of: find.byKey(AddEntryKeys.columnKey('custom.area')), matching: find.text('custom.area *')), findsOneWidget);

    await fill(tester, opened);
    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(find.descendant(of: find.byKey(AddEntryKeys.columnKey('custom.area')), matching: find.text('en expenses.requiredColumnMissing')), findsOneWidget);
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('FR-41, redix-api #107 R2: a draft is kept with a required column empty, which the API asks only when it is sent', (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.addColumn(itemColumns, 'custom.area', holds: 'number', isRequired: true));
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single['submit'], isFalse);
  });

  testWidgets("BR-11, redix-api #107 R2, R8: a description longer than the API's entryDescriptionMaxLength is refused on the phone with the API's word, and nothing is sent", (tester) async {
    config.apply({'entryDescriptionMaxLength': '10'});
    addTearDown(() => config.apply({}));
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await type(tester, AddEntryKeys.descriptionKey, 'دفعة على الحساب');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidDescription');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('FR-41: each custom column is drawn from what it holds, and its value is sent under its key, a number at two decimals', (tester) async {
    final opened = await openExpense(
      tester,
      arrange: (api, itemColumns) => api
        ..addColumn(itemColumns, 'custom.area', holds: 'number')
        ..addColumn(itemColumns, 'custom.note')
        ..addColumn(itemColumns, 'custom.colour', holds: 'list', choices: [FakeApi.choice('choice-red', 'أحمر'), FakeApi.choice('choice-blue', 'أزرق')])
        ..addColumn(itemColumns, 'custom.day', holds: 'date'),
    );
    await fill(tester, opened);

    await type(tester, AddEntryKeys.columnKey('custom.area'), '١٢٥٫٥');
    await type(tester, AddEntryKeys.columnKey('custom.note'), 'نص');
    await tapVisible(tester, opened.api, AddEntryKeys.columnKey('custom.colour'));
    await act(tester, opened.api, () => tester.tap(find.byKey(AddEntryKeys.columnOptionKey('custom.colour', 'choice-blue').label).hitTestable()));
    await tapVisible(tester, opened.api, AddEntryKeys.columnKey('custom.day'));
    await act(tester, opened.api, () => tester.tap(find.text('OK')));
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final values = opened.api.sentEntries.single['columnValues'] as Map<String, dynamic>;
    expect(values['custom.area'], '125.50');
    expect(values['custom.note'], 'نص');
    expect(values['custom.colour'], 'choice-blue');
    expect(values['custom.day'], DateTime.now().toIso8601String().substring(0, 10));
  });

  testWidgets('redix-api #196 R7, R8: a column the table requires is marked, and one it no longer ticks is asked no more, whatever it holds but the five fixed ones', (tester) async {
    final opened = await openExpense(
      tester,
      arrange: (api, itemColumns) => api.columnsAt(itemColumns)
        ..singleWhere((column) => column['key'] == 'unitPrice')['isRequired'] = true
        ..removeWhere((column) => !const ['entryDate', 'description', 'movement', 'entryAmount', 'account'].contains(column['holds']) && column['key'] != 'unitPrice'),
    );

    await pickItem(tester, opened.api, opened.item);

    expect(find.descendant(of: find.byKey(AddEntryKeys.columnKey('unitPrice')), matching: find.text('سعر الوحدة *')), findsOneWidget);
    for (final fixed in [AddEntryKeys.dateKey, AddEntryKeys.descriptionKey, AddEntryKeys.movementKey, AddEntryKeys.amountKey, AccountField.headingKey]) {
      expect(find.byKey(fixed), findsOneWidget, reason: '$fixed');
    }
    for (final gone in [
      AddEntryKeys.columnKey('quantity'),
      AddEntryKeys.supplierKey,
      PaymentMethodField.choiceKey,
      AddEntryKeys.cameraKey,
    ]) {
      expect(find.byKey(gone), findsNothing, reason: '$gone');
    }
    await chooseMovement(tester, opened.api, MovementType.plus);
    await type(tester, AddEntryKeys.amountKey, '6000');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    expect(opened.api.sentEntries.single.keys, isNot(anyOf(contains('supplierId'), contains('paymentMethodId'), contains('attachmentId'))),
        reason: 'a fact no column asks is not sent, which the API refuses (unknownColumn)');
  });

  testWidgets("redix-api #196 D3: the table's columns are asked in the project's one order, each under its name, and none before a table is chosen", (tester) async {
    final opened = await openExpense(
      tester,
      arrange: (api, _) {
        final columns = api.projectColumnsOf('project-0');
        columns.insert(0, columns.removeAt(columns.indexWhere((column) => column['holds'] == 'description'))..['name'] = 'البيان');
      },
    );
    expect(find.byKey(AddEntryKeys.columnsSectionKey), findsNothing);

    await pickItem(tester, opened.api, opened.item);

    final order = [AddEntryKeys.descriptionKey, AddEntryKeys.dateKey, AddEntryKeys.movementKey, AddEntryKeys.amountKey, AddEntryKeys.supplierKey, AccountField.headingKey, PaymentMethodField.choiceKey];
    final tops = [for (final key in order) tester.getTopLeft(find.byKey(key)).dy];
    expect(tops, [...tops]..sort());
    expect(find.descendant(of: find.byKey(AddEntryKeys.descriptionKey), matching: find.text('البيان')), findsOneWidget);
    expect(shown(tester, AccountField.headingKey), 'الحساب *');
  });

  testWidgets('redix-api #193 R15, findings row 518: the file is asked once a table asks it, under the name of its column', (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.columnOf(itemColumns, 'file')['name'] = 'صورة الفاتورة');
    expect(find.byKey(AddEntryKeys.invoiceNameKey), findsNothing);

    await pickItem(tester, opened.api, opened.item);

    expect(shown(tester, AddEntryKeys.invoiceNameKey), 'صورة الفاتورة');
  });

  for (final (holds, error) in [('supplier', AddEntryKeys.supplierErrorKey), ('paymentMethod', PaymentMethodField.errorKey)]) {
    testWidgets('redix-api #196 R8: a $holds column the table requires, left empty, is refused on sending, its field marked', (tester) async {
      final opened = await openExpense(tester, arrange: (api, itemColumns) => api.columnOf(itemColumns, holds)['isRequired'] = true);

      await pickItem(tester, opened.api, opened.item);
      await chooseMovement(tester, opened.api, MovementType.plus);
      await type(tester, AddEntryKeys.amountKey, '6000');
      await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

      expect(shown(tester, error), 'en expenses.requiredColumnMissing');
      expect(opened.api.sentEntries, isEmpty);
    });
  }

  testWidgets('redix-api #193 R60: an entry sent with no account is refused, its field marked', (tester) async {
    final opened = await openExpense(tester, permissions: managerAndFinance);
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    expect(shown(tester, AccountField.errorKey), 'en expenses.requiredColumnMissing');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('redix-api #211 D2, D8: the movement type starts empty; a table requiring it refuses to send without it, its field marked, and keeps a draft', (tester) async {
    final opened = await openExpense(tester);
    await pickItem(tester, opened.api, opened.item);
    await type(tester, AddEntryKeys.amountKey, '6000');
    expect(tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryKeys.movementKey)).groupValue, MovementType.none);
    expect(shown(tester, AddEntryKeys.movementKey.label), 'نوع الحركة *');

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);
    expect(shown(tester, AddEntryKeys.movementErrorKey), 'en expenses.requiredColumnMissing');
    expect(opened.api.sentEntries, isEmpty);

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    expect(opened.api.sentEntries.single.containsKey('movement'), isFalse);
  });

  testWidgets('redix-api #211 D2: a movement type chosen is changed for the other, never taken back', (tester) async {
    final opened = await openExpense(tester);
    await pickItem(tester, opened.api, opened.item);
    MovementType? chosen() => tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryKeys.movementKey)).groupValue;

    await chooseMovement(tester, opened.api, MovementType.plus);
    await chooseMovement(tester, opened.api, MovementType.plus);
    expect(chosen(), MovementType.plus);

    await chooseMovement(tester, opened.api, MovementType.minus);
    expect(chosen(), MovementType.minus);
  });

  testWidgets('redix-api #193 D4: a stopped choice is not offered', (tester) async {
    final opened = await openExpense(
      tester,
      arrange: (api, itemColumns) =>
          api.addColumn(itemColumns, 'custom.colour', holds: 'list', choices: [FakeApi.choice('choice-red', 'أحمر'), FakeApi.choice('choice-gone', 'أخضر', isOffered: false)]),
    );
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.columnKey('custom.colour'));

    expect(find.byKey(AddEntryKeys.columnOptionKey('custom.colour', 'choice-red')), findsWidgets);
    expect(find.byKey(AddEntryKeys.columnOptionKey('custom.colour', 'choice-gone')), findsNothing);
  });

  testWidgets('redix-api #129 R3: a table without the unit price and the quantity asks neither, and the supplier may be left empty', (tester) async {
    final opened = await openExpense(
      tester,
      arrange: (api, itemColumns) => api.columnsAt(itemColumns).removeWhere((column) => column['key'] == 'unitPrice' || column['key'] == 'quantity'),
    );
    await pickItem(tester, opened.api, opened.item);
    await chooseMovement(tester, opened.api, MovementType.plus);
    await type(tester, AddEntryKeys.amountKey, '6000');
    await tapVisible(tester, opened.api, PaymentMethodField.paymentMethodKey(opened.method));

    expect(find.byKey(AddEntryKeys.columnKey('unitPrice')), findsNothing);
    expect(find.byKey(AddEntryKeys.columnKey('quantity')), findsNothing);
    expect(find.byKey(AddEntryKeys.descriptionKey), findsOneWidget);
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final sent = opened.api.sentEntries.single;
    expect(sent.containsKey('supplierId'), isFalse);
    expect((sent['columnValues'] as Map<String, dynamic>).keys, isNot(contains('unitPrice')));
  });

  testWidgets('redix-api #129 R3: the unit price and the quantity are fields of their columns, sent under their keys', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await type(tester, AddEntryKeys.columnKey('unitPrice'), '230');
    await type(tester, AddEntryKeys.columnKey('quantity'), '5');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final sent = opened.api.sentEntries.single;
    expect((sent['columnValues'] as Map<String, dynamic>)['unitPrice'], '230.00');
    expect((sent['columnValues'] as Map<String, dynamic>)['quantity'], '5.00');
    expect(sent.containsKey('unitPrice'), isFalse);
  });

  testWidgets("redix-api #107 R2: an amount with more than two decimals, or a total of zero, is refused here with the API's word, and nothing is sent", (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await type(tester, AddEntryKeys.amountKey, '6000.125');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidAmount');

    await type(tester, AddEntryKeys.amountKey, '');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidAmount');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('redix-api #193 R17: the amount is always typed, whatever the unit price and the quantity say', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await type(tester, AddEntryKeys.amountKey, '');
    await type(tester, AddEntryKeys.columnKey('unitPrice'), '230');
    await type(tester, AddEntryKeys.columnKey('quantity'), '5');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidAmount');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets("FR-41, redix-api #107 R2: a number column's value below zero is refused here with the API's word, its field marked, and nothing is sent", (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.addColumn(itemColumns, 'custom.area', holds: 'number'));
    await fill(tester, opened);

    await type(tester, AddEntryKeys.columnKey('custom.area'), '-12');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(find.descendant(of: find.byKey(AddEntryKeys.columnKey('custom.area')), matching: find.text('en expenses.invalidColumnValue')), findsOneWidget);
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('choosing another item starts its fields afresh', (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.addColumn(itemColumns, 'custom.area', holds: 'number'));
    await fill(tester, opened);
    await type(tester, AddEntryKeys.columnKey('custom.area'), '12');

    await pickItem(tester, opened.api, opened.otherItem);
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect((opened.api.sentEntries.single['columnValues'] as Map<String, dynamic>).keys, isNot(contains('custom.area')));
  });

  testWidgets("redix-api #196 D5: another table asking the same column keeps what was typed", (tester) async {
    final opened = await openExpense(tester, arrange: (api, itemColumns) => api.addColumn(itemColumns, 'custom.area', holds: 'number'));
    await fill(tester, opened);
    await type(tester, AddEntryKeys.columnKey('custom.area'), '12');

    await tapVisible(tester, opened.api, AddEntryKeys.tableKey);
    await act(tester, opened.api, () => tester.tap(find.byKey(TablePicker.optionKey(tableIdsOf(opened.api, opened.item).last))));
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect((opened.api.sentEntries.single['columnValues'] as Map<String, dynamic>)['custom.area'], '12.00');
  });

  testWidgets('redix-api #193 R19: an item standing alone is offered with no heading over it', (tester) async {
    var alone = <String, Object>{};
    final opened = await openExpense(tester, arrange: (api, _) => alone = api.addStandingItem('project-0', 'رسوم عامة'));
    await tapVisible(tester, opened.api, AddEntryKeys.tableKey);

    expect(find.byKey(TablePicker.optionKey(tableIdsOf(opened.api, alone['id']! as String).first)), findsOneWidget);
    expect(find.byKey(TablePicker.categoryKey('رسوم عامة')), findsNothing);
    expect(find.byKey(TablePicker.categoryKey('التشطيب')), findsOneWidget);
  });

  testWidgets('AC-05.1: the table sheet offers an item added, and searches the items\' and the tables\' names in one spelling, and says when nothing matches', (tester) async {
    var steel = <String, Object>{};
    final opened = await openExpense(tester, arrange: (api, _) => steel = api.addItem(api.categories['project-0']!.single, 'أعمال الحديد'));
    String generalOf(String itemId) => tableIdsOf(opened.api, itemId).first;
    final tiles = tableIdsOf(opened.api, opened.item);
    await tapVisible(tester, opened.api, AddEntryKeys.tableKey);

    await tester.enterText(find.byKey(TablePicker.searchKey), 'مواد');
    await tester.pumpAndSettle();
    expect(find.byKey(TablePicker.optionKey(tiles.last)), findsOneWidget);
    expect(find.byKey(TablePicker.optionKey(generalOf(opened.otherItem))), findsNothing);

    await tester.enterText(find.byKey(TablePicker.searchKey), 'اعمال');
    await tester.pumpAndSettle();
    expect(find.byKey(TablePicker.optionKey(generalOf(steel['id']! as String))), findsOneWidget);
    expect(find.byKey(TablePicker.optionKey(tiles.first)), findsNothing);

    await tester.enterText(find.byKey(TablePicker.searchKey), 'البلاط');
    await tester.pumpAndSettle();
    expect(find.byKey(TablePicker.optionKey(tiles.first)), findsOneWidget);
    expect(find.byKey(TablePicker.optionKey(tiles.last)), findsOneWidget);

    await tester.enterText(find.byKey(TablePicker.searchKey), 'لا شيء');
    await tester.pumpAndSettle();
    expect(find.byKey(TablePicker.noMatchKey), findsOneWidget);
  });

  testWidgets('R10: an item\'s named table takes the purchase', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    final tables = tableIdsOf(opened.api, opened.item);

    await tapVisible(tester, opened.api, AddEntryKeys.tableKey);
    await act(tester, opened.api, () => tester.tap(find.byKey(TablePicker.optionKey(tables.last))));
    expect(chosenTable(tester), 'مواد (البلاط)');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect((opened.api.sentEntries.single['itemId'], opened.api.sentEntries.single['tableId']), (opened.item, tables.last));
  });

  testWidgets('open question 4, AC-40.3: Field is offered only what they hold, and the one account is chosen already and sent', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    expect(find.byKey(AccountField.accountKey(opened.custody)), findsOneWidget);
    expect(find.byKey(AccountField.accountKey(opened.bank)), findsNothing);
    expect(find.byKey(AccountField.accountKey('')), findsNothing, reason: 'redix-api #193 R60: every entry has an account, so "None" is not offered');
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single['accountId'], opened.custody);
  });

  testWidgets('redix-app #109 R5, AC-40.3: only the accounts the chosen method pays from are offered', (tester) async {
    final opened = await openExpense(tester, permissions: managerAndFinance, arrange: (api, _) => payOnlyFrom(api, 'حساب المؤسسة'));
    await fill(tester, opened);

    expect(find.byKey(AccountField.accountKey(opened.bank)), findsOneWidget);
    expect(find.byKey(AccountField.accountKey(opened.custody)), findsNothing);
  });

  testWidgets("redix-app #109 R8, redix-api #107 D7, AC-40.4: a method paying from no account the person holds says so in the API's word, and the expense cannot be sent", (tester) async {
    final opened = await openExpense(tester, arrange: (api, _) => payOnlyFrom(api, 'حساب المؤسسة'));
    await fill(tester, opened);

    expect(shown(tester, AccountField.noAccountForMethodKey), 'en expenses.accountNotOffered');
    expect(tester.widget<FilledButton>(find.byKey(AddEntryKeys.sendKey)).onPressed, isNull);
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
    expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.accountNotOffered');
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('ChargeAnyAccount: Finance is offered every account and chooses one', (tester) async {
    final opened = await openExpense(tester, permissions: managerAndFinance);
    await fill(tester, opened);

    expect(find.byKey(AccountField.accountKey(opened.custody)), findsOneWidget);
    await tapVisible(tester, opened.api, AccountField.accountKey(opened.bank));
    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    expect(opened.api.sentEntries.single['accountId'], opened.bank);
  });

  testWidgets('someone who holds nothing is told so, with no account to choose', (tester) async {
    final opened = await openExpense(tester, arrange: (api, _) => api.accounts['project-0']!.clear());
    await pickItem(tester, opened.api, opened.item);

    expect(find.byKey(AccountField.noAccountKey), findsOneWidget);
    expect(find.byKey(AccountField.accountKey(opened.custody)), findsNothing);
  });

  testWidgets('AC-40.1: a disabled payment method is not on offer', (tester) async {
    final opened = await openExpense(tester);
    final disabled = opened.api.paymentMethods['project-0']!.singleWhere((method) => method['name'] == 'معطّلة')['id']! as String;
    await pickItem(tester, opened.api, opened.item);

    expect(shown(tester, PaymentMethodField.paymentMethodKey(opened.method).label), 'شبكة');
    expect(find.byKey(PaymentMethodField.paymentMethodKey(disabled)), findsNothing);
  });

  testWidgets('findings row 616: Add entry reads the payment methods the API offers, never the whole list', (tester) async {
    final opened = await openExpense(tester);
    await pickItem(tester, opened.api, opened.item);

    expect(opened.api.paymentMethodReads, contains('/projects/project-0/payment-methods/offered'));
    expect(opened.api.paymentMethodReads, isNot(contains('/projects/project-0/payment-methods')));
  });

  testWidgets('a list that cannot be read says so, and Try again reads it', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: field, units: ['الفلة الغربية']);
    await openProject(tester, api, capture: FakeCapture());
    await tester.ensureVisible(find.byKey(HomeScreen.addEntryKey('project-0')));
    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));

    await tester.ensureVisible(find.byKey(AddEntryKeys.retryKey));
    expect(shown(tester, AddEntryKeys.listMessageKey), 'en columns.loadFailed');

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.retryKey)));

    expect(find.byKey(AddEntryKeys.listMessageKey), findsNothing);
  });

  testWidgets('D10: an expense has one date, sent as its payment date, and no payment of its own', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    expect(find.byKey(AddEntryKeys.dateKey), findsOneWidget);

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final body = opened.api.sentEntries.single;
    expect(body['date'], apiDate(riyadhToday()));
    expect(body.containsKey('paymentAmount'), isFalse);
    expect(body.containsKey('bankFees'), isFalse);
  });

  testWidgets('FR-44, findings row 79: Field reaches the supplier sheet from the expense, and goes on with a supplier quick-added', (tester) async {
    final opened = await openExpense(tester);
    await pickItem(tester, opened.api, opened.item);

    await tapVisible(tester, opened.api, AddEntryKeys.supplierKey);
    await tester.enterText(find.byKey(SupplierPicker.searchKey), 'مبلط الغربية');
    await act(tester, opened.api, () => tester.tap(find.byKey(SupplierPicker.quickAddKey)));
    await tester.enterText(find.byKey(SuppliersScreen.vatNumberKey), '311111111111113');
    await act(tester, opened.api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

    expect(shown(tester, AddEntryKeys.supplierKey.label), 'مبلط الغربية');
    expect(shown(tester, AddEntryKeys.supplierDetailsKey), contains('311111111111113'));
  });

  testWidgets('D3: an expense with no file is sent, with no reason asked', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    final body = opened.api.sentEntries.single;
    expect(body.containsKey('attachmentId'), isFalse);
    expect(body['submit'], isTrue);
    expect(shown(tester, messageKeyOf('expenses.sent').label), 'en expenses.sent');
  });

  testWidgets('AC-14.1, AC-14.2, redix-api UC-013, findings row 517 R3: money taken out is sent with its amount as typed, above zero, and its description, naming no bill', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    await chooseMovement(tester, opened.api, MovementType.minus);
    await type(tester, AddEntryKeys.amountKey, '٣٢٠');
    await type(tester, AddEntryKeys.descriptionKey, 'مرتجع البلاط');
    expect(tester.widget<TextField>(find.byKey(AddEntryKeys.amountKey)).keyboardType, const TextInputType.numberWithOptions(decimal: true));

    await tapVisible(tester, opened.api, AddEntryKeys.sendKey);

    final sent = opened.api.sentEntries.single;
    expect((sent['movement'], sent['amount'], sent['description']), ('minus', 320, 'مرتجع البلاط'));
    expect(sent.containsKey('originalEntryId'), isFalse);
  });

  testWidgets("redix-api UC-013: an amount below zero is refused here with the API's word, added or taken out, and nothing is sent", (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    await type(tester, AddEntryKeys.amountKey, '-320');
    await type(tester, AddEntryKeys.descriptionKey, 'مرتجع البلاط');

    for (final movement in MovementType.choices) {
      await chooseMovement(tester, opened.api, movement);
      await tapVisible(tester, opened.api, AddEntryKeys.draftKey);
      expect(shown(tester, AddEntryKeys.messageKey), 'en expenses.invalidAmount', reason: movement.name);
    }
    expect(opened.api.sentEntries, isEmpty);
  });

  testWidgets('redix-api #211 R14, D5: a deduction is kept without saying why', (tester) async {
    final opened = await openExpense(tester);
    await fill(tester, opened);
    await chooseMovement(tester, opened.api, MovementType.minus);
    await type(tester, AddEntryKeys.amountKey, '136');

    await tapVisible(tester, opened.api, AddEntryKeys.draftKey);

    final sent = opened.api.sentEntries.single;
    expect((sent['movement'], sent['amount'], sent['description']), ('minus', 136, ''));
  });

  testWidgets('who holds no recordEntries has no way in', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: member, units: ['الفلة الغربية']);
    await openProject(tester, api);
    expect(isEnabled(tester, HomeScreen.addEntryKey('project-0')), isFalse);
  });

  testWidgets('a finished project offers no new expense', (tester) async {
    final api = FakeApi()..addProject('مشروع E', status: 'finished', permissions: field, units: ['الفلة الشرقية']);
    await openProject(tester, api);

    expect(isEnabled(tester, HomeScreen.addEntryKey('project-0')), isFalse);
  });
}

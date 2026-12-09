// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/contracts/contract.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/report_files.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/structure/item_picker.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

  late FakeApi apiOfDocuments;

  /// A project with a contract running, one overrun and one with no value yet, opened as far as its contracts; [arrange] adds to its category first.
  Future<({FakeApi api, String running, String overrun, String noValue, String item})> openContracts(WidgetTester tester, {String status = 'active', List<String> permissions = managerAndFinance, void Function(FakeApi api, Map<String, Object> category) arrange = _nothing}) async {
    final api = FakeApi()..addProject('مشروع A', status: status, permissions: permissions, units: ['الفلة الغربية']);
    final category = api.addCategory('project-0', 'التشطيب');
    final item = api.addItem(category, 'البلاط');
    arrange(api, category);
    final running = api.addContract('project-0', 'مبلط الغربية', value: 34000, paid: 30000);
    final overrun = api.addContract('project-0', 'مبلط الجنوبية', value: 34000, paid: 35000);
    final noValue = api.addContract('project-0', 'دهان داخلي', paid: 12000);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));
    return (api: api, running: running['id'] as String, overrun: overrun['id'] as String, noValue: noValue['id'] as String, item: item['id'] as String);
  }

  Future<void> tapVisible(WidgetTester tester, FakeApi api, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(find.byKey(key)));
  }

  Future<void> save(WidgetTester tester, FakeApi api) => tapVisible(tester, api, ChangeDialog.saveKey);

  Future<void> pickItem(WidgetTester tester, FakeApi api, String id) async {
    await tapVisible(tester, api, ContractsScreen.itemKey);
    await act(tester, api, () => tester.tap(find.byKey(ItemPicker.optionKey(id))));
  }

  Future<FakeCapture> openAmendWithFiles(WidgetTester tester, PickedFile picked) async {
    final capture = FakeCapture()..files = picked;
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة الغربية']);
    final contract = api.addContract('project-0', 'مبلط الغربية', value: 34000);
    contract['documents'] = [
      {'id': 'kept-document', 'fileName': 'العقد.pdf', 'contentType': 'application/pdf'},
    ];
    apiOfDocuments = api;
    await openProject(tester, api, capture: capture);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));
    await act(tester, api, () => tester.tap(find.byKey(ContractsScreen.menuKey(contract['id']! as String))));
    await act(tester, api, () => tester.tap(find.byKey(ContractsScreen.editKey)));
    return capture;
  }

  final pdf = PickedFile('ملحق.pdf', '/phone/ملحق.pdf', Uint8List.fromList([0x25, 0x50, 0x44, 0x46]));

  testWidgets('BR-10: what waits for approval shows beside what was paid, and leaves the remaining alone', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة الغربية']);
    final contract = api.addContract('project-0', 'مبلط الغربية', value: 34000, paid: 30000, pending: 2000);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();

    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    final id = contract['id']! as String;
    expect(text(tester, ContractsScreen.pendingKey(id)), 'en contracts.pending 2,000.00 · 2,000.00 en contracts.afterApproval');
    expect(text(tester, ContractsScreen.remainingKey(id)), '4,000.00');
  });

  testWidgets("the dialog shows a contract's documents, and a document picked is kept and named on save", (tester) async {
    await openAmendWithFiles(tester, pdf);
    final api = apiOfDocuments;
    expect(text(tester, ContractsScreen.documentKey('kept-document')), 'العقد.pdf');

    await tapVisible(tester, api, ContractsScreen.addDocumentKey);
    expect(api.sentAttachments, hasLength(1));
    await save(tester, api);

    final (path, body) = api.sentSettingsChanges.single;
    expect(path, endsWith('/contracts/contract-0'));
    expect((body['attachmentIds'] as List<dynamic>).single, startsWith('attachment-'));
  });

  testWidgets("findings row 138: a contract's document may be any file, and goes up as a document, as the project's Documents do", (tester) async {
    await openAmendWithFiles(tester, PickedFile('quantities.xlsx', '/phone/quantities.xlsx', Uint8List.fromList([0x50, 0x4B, 0x03, 0x04])));
    final api = apiOfDocuments;

    await tapVisible(tester, api, ContractsScreen.addDocumentKey);

    expect(api.sentAttachmentPaths.single, '/projects/project-0/attachments/document');
    expect(text(tester, ContractsScreen.documentKey(api.keptAttachmentIds.single)), 'quantities.xlsx');
  });

  testWidgets('a document the API refuses says why, and nothing is named on save', (tester) async {
    await openAmendWithFiles(tester, pdf);
    final api = apiOfDocuments..attachmentAnswer = (status: 400, code: 'invalidFileType');

    await tapVisible(tester, api, ContractsScreen.addDocumentKey);

    expect(tester.widget<Text>(find.byKey(ContractsScreen.documentMessageKey)).data, 'en attachments.invalidFileType');
    await save(tester, api);
    expect(api.sentSettingsChanges.single.$2.containsKey('attachmentIds'), isFalse);
  });

  testWidgets('going back from the files keeps nothing', (tester) async {
    await openAmendWithFiles(tester, PickedFile.none());
    final api = apiOfDocuments;

    await tapVisible(tester, api, ContractsScreen.addDocumentKey);

    expect(api.sentAttachments, isEmpty);
    expect(find.byKey(ContractsScreen.documentMessageKey), findsNothing);
  });

  testWidgets('FR-07, AC-31.1, redix-api #197 R4: each contract shows its name, item and figures', (tester) async {
    final opened = await openContracts(tester);

    expect(text(tester, ContractsScreen.nameKey(opened.running)), 'مبلط الغربية');
    expect(text(tester, ContractsScreen.termsKey(opened.running)), 'البلاط');
    expect(text(tester, ContractsScreen.valueOfKey(opened.running)), '34,000.00');
    expect(text(tester, ContractsScreen.paidKey(opened.running)), '30,000.00');
  });

  testWidgets('AC-07.1: a contract shows what remains of it, and how it stands', (tester) async {
    final opened = await openContracts(tester);

    expect(text(tester, ContractsScreen.remainingKey(opened.running)), '4,000.00');
    expect(text(tester, ContractsScreen.standingKey(opened.running).label), 'en contracts.running');
  });

  testWidgets('AC-07.1, AC-31.1: an overrun shows its remaining in brackets, with an alert', (tester) async {
    final opened = await openContracts(tester);

    expect(text(tester, ContractsScreen.remainingKey(opened.overrun)), '(1,000.00)');
    expect(text(tester, ContractsScreen.standingKey(opened.overrun).label), 'en contracts.overrun');
    expect(tester.widget<LinearProgressIndicator>(find.byKey(ContractsScreen.progressKey(opened.overrun))).value, 1);
  });

  testWidgets('a contract with no value yet has nothing to remain, so what waits stands alone', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance, units: ['الفلة الغربية']);
    final contract = api.addContract('project-0', 'دهان داخلي', paid: 12000, pending: 500);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();

    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    expect(text(tester, ContractsScreen.pendingKey(contract['id']! as String)), 'en contracts.pending 500.00');
  });

  testWidgets('AC-07.2, redix-api #197 R2: a contract with no value yet adds up, with no remaining and no alert', (tester) async {
    final opened = await openContracts(tester);

    expect(text(tester, ContractsScreen.valueOfKey(opened.noValue)), 'en contracts.valueNotSet');
    expect(text(tester, ContractsScreen.paidKey(opened.noValue)), '12,000.00');
    expect(text(tester, ContractsScreen.remainingKey(opened.noValue)), '—');
    expect(text(tester, ContractsScreen.standingKey(opened.noValue).label), 'en contracts.noValue');
  });

  testWidgets('a contract with nothing paid has not started', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    final contract = api.addContract('project-0', 'الدرابزين', value: 19000, unitPrice: 380, quantity: 50)['id'] as String;
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    expect(text(tester, ContractsScreen.standingKey(contract).label), 'en contracts.notStarted');
    expect(text(tester, ContractsScreen.termsKey(contract)), 'البلاط · 380 × 50');
  });

  testWidgets('the filters count their contracts and keep only those', (tester) async {
    final opened = await openContracts(tester);
    await openFilters(tester, opened.api);

    expect(text(tester, ContractsScreen.filterKey(ContractFilter.all).label), 'en contracts.filterAll · 3');
    expect(text(tester, ContractsScreen.filterKey(ContractFilter.overrun).label), 'en contracts.filterOverrun · 1');
    expect(text(tester, ContractsScreen.filterKey(ContractFilter.noValue).label), 'en contracts.filterNoValue · 1');

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.filterKey(ContractFilter.overrun))));
    expect(find.byKey(ContractsScreen.nameKey(opened.overrun)), findsOneWidget);
    expect(find.byKey(ContractsScreen.nameKey(opened.running)), findsNothing);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.filterKey(ContractFilter.noValue))));
    expect(find.byKey(ContractsScreen.nameKey(opened.noValue)), findsOneWidget);
    expect(find.byKey(ContractsScreen.nameKey(opened.overrun)), findsNothing);
  });

  testWidgets('a filter that keeps no contract says there are none rather than showing a blank page', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.addContract('project-0', 'مبلط الغربية', value: 34000, paid: 30000);
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    await openFilters(tester, api);
    await act(tester, api, () => tester.tap(find.byKey(ContractsScreen.filterKey(ContractFilter.overrun))));

    expect(text(tester, ApiListBody.emptyKey), 'en contracts.empty');
  });

  testWidgets("UC-020, redix-api #107 R2, R8: notes longer than the API's contractNotesMaxLength are refused in the dialog with the API's word, and nothing is sent", (tester) async {
    config.apply({'contractNotesMaxLength': '10'});
    addTearDown(() => config.apply({}));
    final opened = await openContracts(tester);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await pickItem(tester, opened.api, opened.item);
    await tester.enterText(find.byKey(ContractsScreen.valueKey), '34000');
    await tester.enterText(find.byKey(ContractsScreen.notesKey), 'دفعات شهرية على مراحل');
    await save(tester, opened.api);

    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidNotes');
    expect(opened.api.sentSettingsChanges, isEmpty);
  });

  testWidgets("UC-020, redix-api #107 R2, #197 R4: a name longer than the API's nameMaxLength is refused in the dialog with the API's word, and nothing is sent", (tester) async {
    config.apply({'nameMaxLength': '5'});
    addTearDown(() => config.apply({}));
    final opened = await openContracts(tester);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tester.enterText(find.byKey(ContractsScreen.tableNameKey), 'مبلط الغربية');
    await pickItem(tester, opened.api, opened.item);
    await save(tester, opened.api);

    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidName');
    expect(opened.api.sentSettingsChanges, isEmpty);
  });

  testWidgets('redix-api #197 R4: a name another table of the item has is refused by the API in its word, and the dialog stays', (tester) async {
    final opened = await openContracts(tester);
    opened.api.settingsAnswer = (status: 409, code: 'tableNameTaken');

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tester.enterText(find.byKey(ContractsScreen.tableNameKey), 'البلاط');
    await pickItem(tester, opened.api, opened.item);
    await save(tester, opened.api);

    expect(text(tester, ChangeDialog.messageKey), 'en contracts.tableNameTaken');
    expect(find.byKey(ContractsScreen.tableNameKey), findsOneWidget);
  });

  testWidgets('redix-api #197 R1, R4: adding sends the name, item and terms, and asks no contractor', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    expect(find.byKey(const Key('contracts.contractor')), findsNothing);
    await tester.enterText(find.byKey(ContractsScreen.tableNameKey), ' مبلط الشرقية ');
    await pickItem(tester, opened.api, opened.item);
    await tester.enterText(find.byKey(ContractsScreen.valueKey), '٣٤٬٠٠٠');
    await tester.enterText(find.byKey(ContractsScreen.unitPriceKey), '380');
    await tester.enterText(find.byKey(ContractsScreen.quantityKey), '89.47');
    await tester.enterText(find.byKey(ContractsScreen.notesKey), 'دفعات شهرية');
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$1, '/projects/project-0/contracts');
    expect(opened.api.sentSettingsChanges.single.$2, {
      'itemId': opened.item,
      'name': 'مبلط الشرقية',
      'value': 34000.0,
      'unitPrice': 380.0,
      'quantity': 89.47,
      'notes': 'دفعات شهرية',
    });
    expect(find.byKey(ContractsScreen.tableNameKey), findsNothing);
    expect(text(tester, ContractsScreen.nameKey(opened.api.contracts['project-0']!.last['id']! as String)), 'مبلط الشرقية');
  });

  testWidgets("redix-api #107 step 6: the item picker offers the active items of expenses alone, as the API offers them, so no other item is sent (itemNotOffered)", (tester) async {
    late String revenue, disabled, another;
    final opened = await openContracts(tester, arrange: (api, category) {
      revenue = api.addItem(api.addCategory('project-0', 'الإيرادات', isRevenue: true), 'بيع الوحدات', isRevenue: true)['id'] as String;
      disabled = api.addItem(category, 'الدهان', isActive: false)['id'] as String;
      another = api.addItem(category, 'الكهرباء')['id'] as String;
    });

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tapVisible(tester, opened.api, ContractsScreen.itemKey);

    expect(find.byKey(ItemPicker.optionKey(opened.item)), findsOneWidget);
    expect(find.byKey(ItemPicker.optionKey(another)), findsOneWidget);
    expect(find.byKey(ItemPicker.optionKey(revenue)), findsNothing, reason: 'redix-api #193 G25: revenue has no contracts');
    expect(find.byKey(ItemPicker.optionKey(disabled)), findsNothing, reason: 'disabled');
  });

  testWidgets('an item not chosen is sent as nothing chosen, which the API refuses by name, and the dialog stays', (tester) async {
    final opened = await openContracts(tester);
    opened.api.settingsAnswer = (status: 400, code: 'itemNotOffered');

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tester.enterText(find.byKey(ContractsScreen.valueKey), '1000');
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$2['itemId'], '00000000-0000-0000-0000-000000000000');
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.itemNotOffered');
  });

  testWidgets('redix-api #197 R2, R3: a value left empty sends 0, a contract with no value yet, which then adds up with no remaining; the dialog has no open-value switch', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    expect(find.byKey(const Key('contracts.openValue')), findsNothing);
    await tester.enterText(find.byKey(ContractsScreen.tableNameKey), 'دهان خارجي');
    await pickItem(tester, opened.api, opened.item);
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$2['value'], 0.0);
    expect(opened.api.sentSettingsChanges.single.$2.containsKey('isOpenValue'), isFalse);
    final added = opened.api.contracts['project-0']!.last['id']! as String;
    expect(text(tester, ContractsScreen.valueOfKey(added)), 'en contracts.valueNotSet');
    expect(text(tester, ContractsScreen.remainingKey(added)), '—');
  });

  testWidgets('redix-api #197 R6: a value of 0 typed is accepted as no value set yet', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await pickItem(tester, opened.api, opened.item);
    await tester.enterText(find.byKey(ContractsScreen.valueKey), '0');
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$2['value'], 0.0);
  });

  testWidgets("UC-020, redix-api #107 R2, #197 R6: a value or a unit price below zero, a value or a quantity with more than two decimals are refused before anything is sent, each in the API's word", (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tester.enterText(find.byKey(ContractsScreen.valueKey), '-1');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidValue');

    await tester.enterText(find.byKey(ContractsScreen.valueKey), '1000.125');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidValue');

    await tester.enterText(find.byKey(ContractsScreen.valueKey), '1000');
    await tester.enterText(find.byKey(ContractsScreen.unitPriceKey), '-5');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidUnitPrice');

    await tester.enterText(find.byKey(ContractsScreen.unitPriceKey), '');
    await tester.enterText(find.byKey(ContractsScreen.quantityKey), '2.125');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidQuantity');

    expect(opened.api.sentSettingsChanges, isEmpty);
  });

  testWidgets('figures that are not numbers are refused before anything is sent', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.addKey)));
    await tester.enterText(find.byKey(ContractsScreen.valueKey), 'x');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidValue');

    await tester.enterText(find.byKey(ContractsScreen.valueKey), '1000');
    await tester.enterText(find.byKey(ContractsScreen.unitPriceKey), 'x');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidUnitPrice');

    await tester.enterText(find.byKey(ContractsScreen.unitPriceKey), '');
    await tester.enterText(find.byKey(ContractsScreen.quantityKey), 'x');
    await save(tester, opened.api);
    expect(text(tester, ChangeDialog.messageKey), 'en contracts.invalidQuantity');

    expect(opened.api.sentSettingsChanges, isEmpty);
  });

  testWidgets('redix-api #197 R4: a contract offers its name and item, starting from what it has, and sends them', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.editKey)));

    expect(tester.widget<TextField>(find.byKey(ContractsScreen.tableNameKey)).controller!.text, 'مبلط الغربية');
    expect(tester.widget<ItemPicker>(find.byKey(ContractsScreen.itemKey)).itemName, 'البلاط');
    await tester.enterText(find.byKey(ContractsScreen.tableNameKey), 'مبلط الواجهة');
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$2, containsPair('name', 'مبلط الواجهة'));
    expect(opened.api.sentSettingsChanges.single.$2, containsPair('itemId', 'item-of-contract'));
    expect(text(tester, ContractsScreen.nameKey(opened.running)), 'مبلط الواجهة');
  });

  testWidgets('a refused change of item stays in the dialog and says why', (tester) async {
    final opened = await openContracts(tester);
    opened.api.settingsAnswer = (status: 400, code: 'itemNotOffered');

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.editKey)));
    await save(tester, opened.api);

    expect(text(tester, ChangeDialog.messageKey), 'en contracts.itemNotOffered');
  });

  testWidgets('redix-api #200 D1: amending a contract with payments starts from it and still offers its item, which moves with them', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.editKey)));

    expect(tester.widget<ItemPicker>(find.byKey(ContractsScreen.itemKey)).itemName, 'البلاط');
    expect(tester.widget<TextField>(find.byKey(ContractsScreen.valueKey)).controller!.text, '34000');

    await tester.enterText(find.byKey(ContractsScreen.valueKey), '36000');
    await tester.enterText(find.byKey(ContractsScreen.notesKey), 'زيادة بملحق');
    await save(tester, opened.api);

    expect(opened.api.sentSettingsChanges.single.$1, 'PUT /projects/project-0/contracts/${opened.running}');
    expect(opened.api.sentSettingsChanges.single.$2, {'itemId': 'item-of-contract', 'name': 'مبلط الغربية', 'value': 36000.0, 'unitPrice': 0.0, 'quantity': 0.0, 'notes': 'زيادة بملحق'});
    expect(text(tester, ContractsScreen.valueOfKey(opened.running)), '36,000.00');
    expect(text(tester, ContractsScreen.contractNotesKey(opened.running)), 'زيادة بملحق');
  });

  testWidgets('saving with the keyboard up closes it with the dialog', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.editKey)));
    await tester.tap(find.byKey(ContractsScreen.valueKey));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await save(tester, opened.api);

    expect(find.byKey(ContractsScreen.valueKey), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('a disabled contract stays on the list, marked, and can be enabled', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.disableKey)));
    expect(text(tester, ContractsScreen.standingKey(opened.running).label), 'en contracts.disabled');

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.enableKey)));
    expect(text(tester, ContractsScreen.standingKey(opened.running).label), 'en contracts.running');
  });

  testWidgets('a project with no contracts says so', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    expect(text(tester, ApiListBody.emptyKey), 'en contracts.empty');
  });

  testWidgets('redix-api #208 R1: without editing contracts they show with nothing to change: a contract\'s ⋮ holds Edit gray beside its files', (tester) async {
    final opened = await openContracts(tester, permissions: field);

    expect(text(tester, ContractsScreen.remainingKey(opened.running)), '4,000.00');
    expect(isEnabled(tester, ContractsScreen.addKey), isFalse);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    expect(isEnabled(tester, ContractsScreen.editKey), isFalse);
    expect(find.byKey(ContractsScreen.fileKey(ReportFileKind.pdf)), findsOneWidget);
  });

  testWidgets('a finished project shows its contracts with nothing to change: a contract\'s ⋮ holds Edit and Disable gray beside its files', (tester) async {
    final opened = await openContracts(tester, status: 'finished');

    expect(isEnabled(tester, ContractsScreen.addKey), isFalse);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    expect(isEnabled(tester, ContractsScreen.editKey), isFalse);
    expect(isEnabled(tester, ContractsScreen.disableKey), isFalse);
    expect(find.byKey(ContractsScreen.fileKey(ReportFileKind.pdf)), findsOneWidget);
  });

  testWidgets('a list that cannot be read says so', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api);
    await showProjectSetting(tester, HomeScreen.contractsKey('project-0'));
    await tester.ensureVisible(projectSettingPages);
    await tester.pumpAndSettle();
    api.online = false;
    await scrollAndTap(tester, api, HomeScreen.contractsKey('project-0'));

    expect(text(tester, ApiListBody.messageKey), 'en contracts.loadFailed');
  });

  testWidgets('the owner, 12 Nov 2026: tapping a contract opens its own table, read from that contract\'s report', (tester) async {
    final opened = await openContracts(tester);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.nameKey(opened.running))));

    expect(find.byKey(ItemReportScreen.totalKey), findsOneWidget);
    expect(opened.api.itemReportReads.last, '/projects/project-0/reports/contracts/${opened.running}');
  });

  testWidgets('redix-api #131, #208 R3: without seeContractReports a contract shows and opens no table, its report being a report', (tester) async {
    final opened = await openContracts(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'seeContractReports') permission]);

    expect(isEnabled(tester, ContractsScreen.nameKey(opened.running).body), isFalse);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.nameKey(opened.running))));

    expect(find.byKey(ItemReportScreen.totalKey), findsNothing);
    expect(opened.api.itemReportReads, isEmpty);
  });

  testWidgets('the owner, 12 Nov 2026, redix-api #131: a contract\'s ⋮ holds its PDF and Excel for whoever holds «يُصدر التقارير», and Contracts holds no file buttons of its own', (tester) async {
    final opened = await openContracts(tester, permissions: managerAndFinance);
    expect(find.byKey(ReportFileButtons.buttonKey('contracts', ReportFileKind.pdf)), findsNothing);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));
    expect(find.byKey(ContractsScreen.fileKey(ReportFileKind.excel)), findsOneWidget);
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.fileKey(ReportFileKind.pdf))));

    expect(find.byKey(ReportFileButtons.handingKey('مبلط الغربية', ReportFileKind.pdf, FileHandling.share)), findsOneWidget);
  });

  testWidgets('redix-api #131, #208 R3: without downloadReports a contract\'s ⋮ shows its PDF and Excel gray, saying why, beside what its other permissions allow', (tester) async {
    final opened = await openContracts(tester, permissions: [for (final permission in managerAndFinance) if (permission != 'downloadReports') permission]);

    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.menuKey(opened.running))));

    expect(find.byKey(ContractsScreen.editKey), findsOneWidget);
    expect(isEnabled(tester, ContractsScreen.fileKey(ReportFileKind.pdf)), isFalse);
    expect(isEnabled(tester, ContractsScreen.fileKey(ReportFileKind.excel)), isFalse);
    expect((text(tester, ContractsScreen.fileKey(ReportFileKind.pdf).subtitle), text(tester, ContractsScreen.fileKey(ReportFileKind.excel).subtitle)), ('en permissions.needs «en permissions.downloadReports»', 'en permissions.needs «en permissions.downloadReports»'));
    await act(tester, opened.api, () => tester.tap(find.byKey(ContractsScreen.fileKey(ReportFileKind.pdf)), warnIfMissed: false));
    expect(opened.api.sentFileReads, isEmpty);
  });
}

/// Adds nothing to the project before its contracts open.
void _nothing(FakeApi api, Map<String, Object> category) {}

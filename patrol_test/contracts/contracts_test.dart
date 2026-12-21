// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/attachments/attachment_screen.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/contracts/contract.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/format/number_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/reports/item_report_screen.dart';
import 'package:redix/reports/report_files.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/structure/item_picker.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/made_up_invoice.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/search_steps.dart';
import '../support/steps.dart';

/// Signs [person] in and opens Contracts.
Future<void> onContracts(PatrolIntegrationTester $, Person person) async {
  await $.fromTheHome(person, HomeScreen.contractsKey(person.projectId));
  await $.reach($(ContractsScreen.addKey));
}

/// The standing of the contract [id] says [text].
Future<void> standsAs(PatrolIntegrationTester $, String id, String text) => $.says(ContractsScreen.standingKey(id).label, text);

/// A payment of [amount] on [contract], approved.
Future<void> paid(Person manager, MadeContract contract, num amount) async {
  await Given.entriesApproved(manager, [await Given.contractorPayment(manager, contract, amount: amount)]);
}

/// Picks the first item a contract can take in the dialog showing now.
Future<void> pickItem(PatrolIntegrationTester $, Person person, String name) async {
  await $.tapOn(ContractsScreen.itemKey);
  final id = await $.idOf('itemPicker.option.', () => Given.itemNamed(person, name));
  await $.goTo($(ItemPicker.optionKey(id)));
  await $(ItemPicker.optionKey(id)).tap();
  await $.pumpAndSettle();
}

void main() {
  phoneClass('Contracts (UC-020)', () {
    phoneCase('redix-api #197 R1, R4: a contract is added with its name, item and value, and asks no contractor', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      await onContracts($, manager);
      await $.tapOn(ContractsScreen.addKey);
      expect($(const Key('contracts.contractor')), findsNothing);
      await $.fill(ContractsScreen.tableNameKey, 'مبلط الغربية');
      await pickItem($, manager, 'البناء');
      await $.fill(ContractsScreen.valueKey, '34000');
      await $.picture('contract-dialog');
      await $(ChangeDialog.saveKey).tap();
      final id = await $.idOf('contracts.name.', () => Given.contractWith(manager, 'مبلط الغربية'));
      await $.says(ContractsScreen.valueOfKey(id), '34,000.00');
      await $.picture('contracts');
    });

    phoneCase('redix-api #197 R4: a name another table of the item has is refused, and the dialog stays', ($) async {
      final manager = await Given.manager();
      await onContracts($, manager);
      await $.tapOn(ContractsScreen.addKey);
      await $.fill(ContractsScreen.tableNameKey, 'البناء');
      await pickItem($, manager, 'البناء');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.contractsTableNameTaken);
    });

    phoneCase('amending starts from the contract, and saving keeps it', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 34000);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.reach($(ContractsScreen.valueKey));
      expect($.typed(ContractsScreen.valueKey), contains('34000'));
      await $(ChangeDialog.saveKey).tap();
      await $.gone($(ContractsScreen.valueKey));
      await $.says(ContractsScreen.valueOfKey(contract.id), '34,000.00');
    });

    phoneCase('FR-07, redix-api #197 R4: each contract shows its name, item and figures', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await paid(manager, contract, 400);
      await onContracts($, manager);
      await $.says(ContractsScreen.nameKey(contract.id), contract.name);
      await $.says(ContractsScreen.valueOfKey(contract.id), '1,000.00');
      await $.says(ContractsScreen.paidKey(contract.id), '400.00');
    });

    phoneCase('AC-07.1: it shows what remains, and how it stands', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await paid(manager, contract, 400);
      await onContracts($, manager);
      await $.says(ContractsScreen.remainingKey(contract.id), '600.00');
      await standsAs($, contract.id, $.words.contractsRunning);
    });

    phoneCase('AC-07.1: an overrun shows in brackets, with an alert', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await paid(manager, contract, 1500);
      await onContracts($, manager);
      await $.says(ContractsScreen.remainingKey(contract.id), '(500.00)');
      await standsAs($, contract.id, $.words.contractsOverrun);
    });

    phoneCase('AC-07.2, redix-api #197 R2: a contract with no value yet has no remaining and no alert', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 0);
      await paid(manager, contract, 1200);
      await onContracts($, manager);
      await $.says(ContractsScreen.remainingKey(contract.id), '—');
      await standsAs($, contract.id, $.words.contractsNoValue);
    });

    phoneCase('redix-api #197 R2: a value left empty adds a contract with no value yet; the dialog has no open-value switch', ($) async {
      final manager = await Given.manager();
      await onContracts($, manager);
      await $.tapOn(ContractsScreen.addKey);
      expect($(const Key('contracts.openValue')), findsNothing);
      await $.fill(ContractsScreen.tableNameKey, 'دهان خارجي');
      await pickItem($, manager, 'البناء');
      await $(ChangeDialog.saveKey).tap();
      final id = await $.idOf('contracts.name.', () => Given.contractWith(manager, 'دهان خارجي'));
      await $.says(ContractsScreen.valueOfKey(id), $.words.contractsValueNotSet);
      await $.says(ContractsScreen.remainingKey(id), '—');
    });

    phoneCase('a contract with nothing paid says not started', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      await $.reach($(ContractsScreen.nameKey(contract.id)));
      await standsAs($, contract.id, $.words.contractsNotStarted);
    });

    phoneCase('the filters count their contracts and keep only those', ($) async {
      final manager = await Given.manager();
      final running = await Given.contract(manager, value: 1000);
      final overrun = await Given.contract(manager, value: 100);
      await paid(manager, overrun, 200);
      await onContracts($, manager);
      await $.reach($(ContractsScreen.nameKey(running.id)));
      await $.openFilters();
      await $.says(ContractsScreen.filterKey(ContractFilter.overrun).label, '${$.words.contractsFilterOverrun} · 1');
      await $.tapOn(ContractsScreen.filterKey(ContractFilter.overrun));
      await $.gone($(ContractsScreen.nameKey(running.id)));
      await $.reach($(ContractsScreen.nameKey(overrun.id)));
    });

    phoneCase('redix-api #197 R4: amending changes a contract\'s name', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.fill(ContractsScreen.tableNameKey, 'مقاول جديد');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ContractsScreen.nameKey(contract.id), 'مقاول جديد');
    });

    phoneCase('saving with the keyboard up closes it with the dialog', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.fill(ContractsScreen.valueKey, '2000');
      await $(ChangeDialog.saveKey).tap();
      await $.gone($(ContractsScreen.valueKey));
      await $.until(() => $.tester.view.viewInsets.bottom == 0);
      expect($.tester.view.viewInsets.bottom, 0);
      await $.says(ContractsScreen.valueOfKey(contract.id), '2,000.00');
    });

    phoneCase('disabled, it stays on the list, marked, and can be enabled', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.disableKey);
      await standsAs($, contract.id, $.words.contractsDisabled);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.enableKey);
      await standsAs($, contract.id, $.words.contractsNotStarted);
    });

    phoneCase('UC-021: a contract\'s document is kept and named on save, and opens when tapped', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.pickFromThePhone(ContractsScreen.addDocumentKey, madeUpDocumentName, madeUpDocument);
      await $(find.text(madeUpDocumentName)).waitUntilExists();
      await $(ChangeDialog.saveKey).tap();
      await $.gone($(ContractsScreen.valueKey));
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.reach($(ContractsScreen.documentsHeadingKey));
      final document = (await Given.contractDocumentIds(manager, contract.id)).single;
      await $.says(ContractsScreen.documentKey(document), madeUpDocumentName);
      await $.tapOn(ContractsScreen.openDocumentKey(document));
      await $.reach($(AttachmentScreen.openFileKey));
    });

    phoneCase('AC-31.1, the owner, 12 Nov 2026: a contract\'s ⋮ saves its own workbook in the phone\'s Download folder', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      for (final kind in ReportFileKind.values) {
        expect($(ReportFileButtons.buttonKey('contracts', kind)), findsNothing);
      }
      await $.goTo($(ContractsScreen.nameKey(contract.id)));
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.fileKey(ReportFileKind.excel));
      await $.tapOn(ReportFileButtons.handingKey(contract.name, ReportFileKind.excel, FileHandling.save));
      await $.messageShows('reports.downloaded');
      await Pc.expectDownloaded(contract.name);
    });

    phoneCase('the owner, 12 Nov 2026: tapping a contract opens its own table, with its payments and what remains', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await Given.entriesApproved(manager, [await Given.contractorPayment(manager, contract, amount: 400)]);
      await onContracts($, manager);
      await $.goTo($(ContractsScreen.nameKey(contract.id)));
      expect($(ContractsScreen.nameKey(contract.id).subtitle), findsNothing);
      await $.tapOn(ContractsScreen.nameKey(contract.id).body);
      await $.reach($(ItemReportScreen.tableKey(contract.id)));
      await $.says(ItemReportScreen.tableKey(contract.id).title, contract.name);
      await $.says(ItemReportScreen.tableTotalKey(contract.id), formatMoney(400));
    });

    phoneCase('redix-api #200 D1: a contract with payments moves to another item, its payments with it', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager, value: 1000);
      await paid(manager, contract, 400);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await pickItem($, manager, 'الحديد');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ContractsScreen.termsKey(contract.id), 'الحديد');
      await $.says(ContractsScreen.paidKey(contract.id), '400.00');
    });

    phoneCase('a filter that keeps no contract says there are none', ($) async {
      final manager = await Given.manager();
      await Given.contract(manager);
      await onContracts($, manager);
      await $.filterBy(ContractsScreen.filterKey(ContractFilter.overrun));
      await $.says(ApiListBody.emptyKey, $.words.contractsEmpty);
    });

    phoneCase('with no item chosen the API refuses, and the dialog stays', ($) async {
      final manager = await Given.manager();
      await onContracts($, manager);
      await $.tapOn(ContractsScreen.addKey);
      await $.fill(ContractsScreen.valueKey, '1000');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.contractsItemNotOffered);
      expect($(ContractsScreen.valueKey), findsOneWidget);
    });

    phoneCase('figures that are not numbers are refused before sending', ($) async {
      final manager = await Given.manager();
      await onContracts($, manager);
      await $.tapOn(ContractsScreen.addKey);
      await $.fill(ContractsScreen.valueKey, 'abc');
      await $(ChangeDialog.saveKey).tap();
      await $.says(ChangeDialog.messageKey, $.words.contractsInvalidValue);
    });

    phoneCase('UC-021: a document over 25 MB is refused, and the dialog says why', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await onContracts($, manager);
      await $.menuChoice(ContractsScreen.menuKey(contract.id), ContractsScreen.editKey);
      await $.pickFromThePhone(ContractsScreen.addDocumentKey, 'made-up-large.pdf', Uint8List(26 * 1024 * 1024));
      await $.says(ContractsScreen.documentMessageKey, $.words.attachmentsFileTooLarge);
    });

    phoneCase('a project with no contracts says so', ($) async {
      final manager = await Given.manager();
      await onContracts($, manager);
      await $.says(ApiListBody.emptyKey, $.words.contractsEmpty);
    });

    phoneCase('redix-api #208 R12: a member who only sees the contracts finds nothing to change: a contract\'s ⋮ holds Edit gray beside its files', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager);
      await onContracts($, member);
      await $.reach($(ContractsScreen.nameKey(contract.id)));
      expect($.isEnabled(ContractsScreen.addKey), isFalse);
      await $.tapOn(ContractsScreen.menuKey(contract.id));
      await $.reach($(ContractsScreen.fileKey(ReportFileKind.pdf)));
      expect($.isEnabled(ContractsScreen.editKey), isFalse);
    });

    phoneCase('redix-api #131, #208 R7: without downloadReports a contract\'s PDF and Excel show gray in its ⋮, saying why', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager, permissions: [Permission.recordEntries, Permission.seeContractReports]);
      await onContracts($, member);
      await $.tapOn(ContractsScreen.menuKey(contract.id));
      await $.reach($(ContractsScreen.fileKey(ReportFileKind.pdf)));
      expect($.isEnabled(ContractsScreen.fileKey(ReportFileKind.pdf)), isFalse);
      expect($.isEnabled(ContractsScreen.fileKey(ReportFileKind.excel)), isFalse);
      await $.says(ContractsScreen.fileKey(ReportFileKind.pdf).subtitle, Permission.downloadReports.lackedIn($.words));
    });

    phoneCase("redix-api findings row 527: holding downloadReports but not seeContractReports, a contract's PDF and Excel show gray, saying it needs seeContractReports", ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager, permissions: [Permission.downloadReports]);
      await onContracts($, member);
      await $.tapOn(ContractsScreen.menuKey(contract.id));
      await $.reach($(ContractsScreen.fileKey(ReportFileKind.excel)));
      expect(($.isEnabled(ContractsScreen.fileKey(ReportFileKind.pdf)), $.isEnabled(ContractsScreen.fileKey(ReportFileKind.excel))), (false, false));
      await $.says(ContractsScreen.fileKey(ReportFileKind.pdf).subtitle, Permission.seeContractReports.lackedIn($.words));
    });

    phoneCase('redix-api #131, #208 R3, R7: without seeContractReports a contract opens no table, saying it needs that permission', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager);
      await onContracts($, member);
      await $.reach($(ContractsScreen.nameKey(contract.id)));
      expect($.isEnabled(ContractsScreen.nameKey(contract.id).body), isFalse);
      await $.says(ContractsScreen.nameKey(contract.id).subtitle, Permission.seeContractReports.lackedIn($.words));
    });

    phoneCase('redix-api #208 R7, R13: a contract whose table is hidden from the person opens no table, saying the table is hidden, though they hold seeContractReports', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager, permissions: [Permission.seeContractReports], unseenTables: [contract.id]);
      await onContracts($, member);
      await $.reach($(ContractsScreen.nameKey(contract.id)));
      expect($.isEnabled(ContractsScreen.nameKey(contract.id).body), isFalse);
      await $.says(ContractsScreen.nameKey(contract.id).subtitle, $.words.permissionsTableHidden);
    });

    phoneCase('a list that cannot be read says so', ($) async {
      final manager = await Given.manager();
      await $.onTheList(manager);
      await Pc.cutNetwork();
      await $.openProject(manager.projectId);
      await $.tapOn(HomeScreen.contractsKey(manager.projectId));
      await $.says(ApiListBody.messageKey, $.words.contractsLoadFailed);
    });

    phoneCase('redix-api #208 R1, R6: someone who edits contracts but neither disables them nor attaches their documents finds Disable and Add document gray', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      final member = await Given.member(manager, permissions: [Permission.seeContracts, Permission.editContracts]);
      await onContracts($, member);
      await $.tapOn(ContractsScreen.menuKey(contract.id));
      await $.reach($(ContractsScreen.disableKey));
      expect($.isEnabled(ContractsScreen.disableKey), isFalse);
      await $(ContractsScreen.editKey).tap();
      await $.goTo($(ContractsScreen.addDocumentKey));
      expect($.isEnabled(ContractsScreen.addDocumentKey), isFalse);
    });
  });
}

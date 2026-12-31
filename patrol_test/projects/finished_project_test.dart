// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/reports/report_file_kind.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/documents/documents_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/payment_methods/payment_methods_screen.dart';
import 'package:redix/suppliers/suppliers_screen.dart';
import 'package:redix/ui/part_keys.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

void main() {
  phoneClass('A finished project is read-only (AC-04.1)', () {
    phoneCase('R13: its home says in one line that it is finished and read-only', ($) async {
      final manager = await Given.manager();
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.says(HomeScreen.finishedKey(manager.projectId).title, '${$.words.projectsFinished} · ${$.words.projectsReadOnly}');
    });

    phoneCase('Users stays open on a finished project', ($) async {
      final manager = await Given.manager();
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.usersKey(manager.projectId));
      await $.idOf('users.name.', () async => manager.id);
    });

    phoneCase('its reports stay available', ($) async {
      final manager = await Given.manager();
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.reportsKey(manager.projectId));
      await $.reach($(ReportsScreen.noneIssuedKey));
    });

    phoneCase('redix-api #208 R1: More info holds Add unit and Close gray', ($) async {
      final manager = await Given.manager();
      await Given.closed(manager);
      await $.onMoreInfo(manager);
      await $.reach($(ProjectInfoScreen.addUnitKey));
      expect($.isEnabled(ProjectInfoScreen.addUnitKey), isFalse);
      await $.goTo($(ProjectInfoScreen.closeKey));
      expect($.isEnabled(ProjectInfoScreen.closeKey), isFalse);
    });

    phoneCase('redix-api #208 R12: payment methods offer nothing to change, each ⋮ holding its choices gray', ($) async {
      final manager = await Given.manager();
      final method = (await Given.paymentMethods(manager)).first['id'] as String;
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.paymentMethodsKey(manager.projectId));
      await $.reach($(PaymentMethodsScreen.nameKey(method)));
      expect($.isEnabled(PaymentMethodsScreen.addKey), isFalse);
      await $.tapOn(PaymentMethodsScreen.menuKey(method));
      expect($.isEnabled(PaymentMethodsScreen.renameKey), isFalse);
      expect($.isEnabled(PaymentMethodsScreen.disableKey), isFalse);
    });

    phoneCase('redix-api #208 R12: accounts offer nothing to change, each ⋮ holding its choices gray', ($) async {
      final manager = await Given.manager();
      final account = await Given.account(manager);
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.accountsKey(manager.projectId));
      await $.reach($(AccountsScreen.nameKey(account)));
      expect($.isEnabled(AccountsScreen.addKey), isFalse);
      await $.tapOn(AccountsScreen.menuKey(account));
      for (final key in [AccountsScreen.editKey, AccountsScreen.disableKey, AccountsScreen.deleteKey]) {
        expect($.isEnabled(key), isFalse, reason: '$key');
      }
    });

    phoneCase('redix-api #208 R12: suppliers offer nothing to change, each ⋮ holding its choices gray', ($) async {
      final manager = await Given.manager();
      final supplier = await Given.supplier(manager);
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.suppliersKey(manager.projectId));
      await $.reach($(SuppliersScreen.nameKey(supplier)));
      expect($.isEnabled(SuppliersScreen.addKey), isFalse);
      await $.tapOn(SuppliersScreen.menuKey(supplier));
      expect($.isEnabled(SuppliersScreen.editKey), isFalse);
      expect($.isEnabled(SuppliersScreen.disableKey), isFalse);
    });

    phoneCase('redix-api #208 R12: contracts offer nothing to change: a contract\'s ⋮ holds Edit and Disable gray beside its files', ($) async {
      final manager = await Given.manager();
      final contract = await Given.contract(manager);
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.contractsKey(manager.projectId));
      await $.reach($(ContractsScreen.valueOfKey(contract.id)));
      expect($.isEnabled(ContractsScreen.addKey), isFalse);
      await $.tapOn(ContractsScreen.menuKey(contract.id));
      await $.reach($(ContractsScreen.fileKey(ReportFileKind.pdf)));
      expect($.isEnabled(ContractsScreen.editKey), isFalse);
      expect($.isEnabled(ContractsScreen.disableKey), isFalse);
    });

    phoneCase('documents offer no Add and no Remove', ($) async {
      final manager = await Given.manager();
      final document = await Given.document(manager);
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.tapOn(HomeScreen.documentsKey(manager.projectId));
      await $.reach($(DocumentsScreen.documentKey(document)));
      expect($.isEnabled(DocumentsScreen.addKey), isFalse);
      expect($(DocumentsScreen.documentKey(document).swipe), findsNothing);
      expect($(DocumentsScreen.documentKey(document).bar), findsNothing);
    });

    phoneCase('Add entry is gray', ($) async {
      final manager = await Given.manager();
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.reach($(HomeScreen.addEntryKey(manager.projectId)));
      expect($.isEnabled(HomeScreen.addEntryKey(manager.projectId)), isFalse);
    });

    phoneCase('an entry does not swipe', ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager, sent: false);
      await Given.closed(manager);
      await $.onTheHome(manager);
      await $.goTo($(EntriesScreen.rowKey(entry)));
      expect($(EntriesScreen.rowKey(entry)), findsOneWidget);
      expect($(EntriesScreen.rowKey(entry).swipe), findsNothing);
      expect($(EntriesScreen.rowKey(entry).bar), findsNothing);
    });
  });
}

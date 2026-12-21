// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:patrol/patrol.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/home/home_screen.dart';

import 'entry_steps.dart';
import 'given.dart';
import 'steps.dart';

/// A project an entry is kept on the phone in: its manager, an account, a purchase table and a supplier.
typedef OfflineProject = ({Person manager, String account, String tableId, String supplier});

/// A new manager's project, ready for an entry kept on the phone (UC-029).
Future<OfflineProject> offlineProject() async {
  final manager = await Given.manager();
  final account = await Given.account(manager);
  return (manager: manager, account: account, tableId: (await Given.firstPurchaseTable(manager)).tableId, supplier: await Given.supplier(manager));
}

/// With the network cut, fills in a purchase, its photo too when [withPhoto], and sends it, keeping it on the phone.
Future<void> keepOnPhone(PatrolIntegrationTester $, OfflineProject made, {String amount = '100', bool withPhoto = false}) async {
  await $.reach($(HomeScreen.addEntryKey(made.manager.projectId)));
  await $(HomeScreen.addEntryKey(made.manager.projectId)).tap();
  await $.pickTable(made.tableId);
  await $.chooseSupplier(made.supplier);
  await $.fillAmount(amount);
  await $.choosePayment(made.manager, made.account, methodId: methods.first);
  if (withPhoto) {
    await $.tapOn(AddEntryScreen.cameraKey);
    await $.reach($(AddEntryScreen.invoicePictureKey));
  }
  await $.sendEntry();
  await $.messageShows('expenses.keptOnPhone');
}

/// The payment methods a case read before the network was cut.
var methods = <String>[];

/// Signs the manager in, reads what Add entry needs while there is a network, and stands on the home.
Future<void> readyOnTheHome(PatrolIntegrationTester $, OfflineProject made) async {
  methods = [for (final method in await Given.paymentMethods(made.manager)) method['id'] as String];
  await $.onTheHome(made.manager);
  await $.tapOn(HomeScreen.addEntryKey(made.manager.projectId));
  await $.pickTable(made.tableId);
  await $.chooseSupplier(made.supplier);
  await $.choosePayment(made.manager, made.account);
  await $.back();
  await $.reach($(HomeScreen.titleKey));
}

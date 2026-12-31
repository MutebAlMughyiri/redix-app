// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/words.dart';

/// What a line of «سجل المشروع» says it was done to, each knowing its word (redix-api #86, D5).
enum HistoryThing {
  /// An entry.
  entry,

  /// An entry's invoice number.
  invoice,

  /// A file attached to an entry.
  file,

  /// An account.
  account,

  /// Who holds an account in custody.
  custody,

  /// Money moved between two accounts.
  transfer,

  /// The accounts' actual balances, checked.
  reconciliation,

  /// A payment method.
  paymentMethod,

  /// A supplier.
  supplier,

  /// A contract.
  contract,

  /// A document kept with a contract.
  contractDocument,

  /// A category.
  category,

  /// An item.
  item,

  /// A table of an item.
  table,

  /// A column of the project (redix-api #196).
  column,

  /// A choice of a column (redix-api #196).
  columnChoice,

  /// The project.
  project,

  /// The project's location, a change of which is a line of its own, since a map link reads as no text (redix-api findings row 523).
  projectLocation,

  /// A unit.
  unit,

  /// The project's time zone.
  timeZone,

  /// A document of the project.
  document,

  /// A periodic report.
  periodicReport,

  /// A permission of a person, named by its word.
  permission(nameIn: _permissionWord),

  /// A person in the project.
  person,

  /// A person's role name.
  roleName,

  /// A person's request to change their permissions (redix-api #112).
  permissionRequest,

  /// A table ticked or unticked for a person (redix-api #106).
  tableSight,

  /// A person's request to join the project by its UUID (redix-api #202).
  joinRequest;

  const HistoryThing({this.nameIn = _asKept});

  /// The key of the word naming it.
  String get wordKey => 'history.thing.$name';

  /// A record's name in words, from the name it has: a permission's is its word, every other's that name (redix-api #225 row 647).
  final String Function(Words words, String name) nameIn;
}

String _asKept(Words words, String name) => name;

String _permissionWord(Words words, String name) => words.text('permissions.$name');

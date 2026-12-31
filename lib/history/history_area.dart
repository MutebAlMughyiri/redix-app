// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What a line of «سجل المشروع» or «سجلي» is filtered under, each knowing its word (redix-api #86).
enum HistoryArea {
  /// The entries, their details, invoices and files.
  entries,

  /// The accounts, custodies, transfers, balance checks and payment methods.
  accounts,

  /// The suppliers and the contracts.
  suppliers,

  /// The categories, items, tables and columns.
  structure,

  /// The project itself: its name, units, time zone, documents and periodic reports.
  project,

  /// The people: their permissions, role names, tables in sight, and who is inactive.
  people,

  /// One's sign-ins and sign-outs.
  signIn,

  /// One's fingerprint or face sign-in.
  biometrics,

  /// One's login and its details.
  details;

  /// The kinds of a project's history, as its kind chip offers them.
  static const inAProject = [entries, accounts, suppliers, structure, project, people];

  /// The kinds of one's own history, as its kind chip offers them.
  static const ofALogin = [signIn, biometrics, details];

  /// The key of the word naming it.
  String get wordKey => 'history.area.$name';
}

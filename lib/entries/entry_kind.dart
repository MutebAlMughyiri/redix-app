// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// What an entry is, named as the API names it, with the word key that names it: the one owner the filter, the entries list and Approvals read (findings row 163).
enum EntryKind {
  /// A purchase from a supplier.
  purchase('entries.purchases'),

  /// A payment to a contractor on a contract.
  contractorPayment('entries.contractorPayments'),

  /// Revenue on a revenue item.
  revenue('categories.sideRevenue'),

  /// Money a partner put into رأس المال or took out of توزيعات الأرباح (redix-api #226).
  partnersEquity('categories.sidePartnersEquity');

  const EntryKind(this.wordKey);

  /// The key of the word that names it.
  final String wordKey;

  /// True for a purchase or a contractor payment, an expense.
  bool get isExpense => this == purchase || this == contractorPayment;
}

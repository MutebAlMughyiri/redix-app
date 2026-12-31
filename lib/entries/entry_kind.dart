// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// What an entry is, named as the API names it, with the word key that names it: the one owner the filter, the entries list and Approvals read (findings row 163).
enum EntryKind {
  /// A purchase from a supplier.
  purchase(WordKey.entriesPurchases),

  /// A payment to a contractor on a contract.
  contractorPayment(WordKey.entriesContractorPayments),

  /// Revenue on a revenue item.
  revenue(WordKey.categoriesSideRevenue),

  /// Money a partner put into رأس المال or took out of توزيعات الأرباح (redix-api #226).
  partnersEquity(WordKey.categoriesSidePartnersEquity);

  const EntryKind(this.wordKey);

  /// The key of the word that names it.
  final String wordKey;

  /// True for a purchase or a contractor payment, an expense.
  bool get isExpense => this == purchase || this == contractorPayment;
}

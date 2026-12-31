// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/word_getters.g.dart';
import 'approvals_screen.dart';

/// One of Approvals' filters (redix-api #183, #235 D7): everything that waits, the purchases, or the contractor payments.
enum ApprovalsFilter {
  /// Everything that waits.
  all(ApprovalsScreen.allKey, WordKey.approvalsAll),

  /// The purchases.
  purchases(ApprovalsScreen.purchasesKey, WordKey.approvalsPurchases),

  /// The contractor payments.
  contractorPayments(ApprovalsScreen.contractorPaymentsKey, WordKey.approvalsContractorPayments);

  const ApprovalsFilter(this.key, this.wordKey);

  /// Its segment's key.
  final Key key;

  /// The key of the word that names it.
  final String wordKey;
}

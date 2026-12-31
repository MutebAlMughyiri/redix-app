// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../accounts/account.dart';
import '../payment_methods/payment_method.dart';

/// What a person chose to pay an entry from, and how (UC-022).
class PaymentChoice {
  /// The account last chosen; empty for none.
  var accountId = '';

  /// The payment method; empty for none.
  var paymentMethodId = '';

  /// The accounts the entry may go through: the active ones of [accounts], and only those its chosen method pays from once one of those [methods] offers is chosen
  /// (redix-app #109), every one for a method they do not offer, as the web's Add entry keeps it (redix-api findings row 616). The one answer Add entry's form and
  /// what it sends both ask.
  List<Account> offeredIn(List<Account> accounts, List<PaymentMethod> methods) {
    final method = methods.where((method) => method.id == paymentMethodId).firstOrNull ?? PaymentMethod.none();
    return accounts.where((account) => account.isActive && (method.id.isEmpty || method.paysFrom(account.id))).toList();
  }

  /// The account it is paid from: the one chosen while [accounts] offer it, or the only one there is while none was chosen, so an entry changed by someone who cannot
  /// see its account is never moved into theirs (findings row 686); empty for none.
  String chosenAccountIn(List<Account> accounts) {
    if (accounts.any((account) => account.id == accountId)) {
      return accountId;
    }
    return accountId.isEmpty && accounts.length == 1 ? accounts.single.id : '';
  }
}

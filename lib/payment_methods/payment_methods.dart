// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import '../naming/naming.dart';
import '../words/word_getters.g.dart';
import 'payment_method.dart';

/// A project's payment methods (UC-014), and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class PaymentMethods extends ApiList<PaymentMethod> {
  /// The payment methods of the project [projectId], seen through [session].
  PaymentMethods(Session session, this.projectId) : super(session, '/projects/$projectId/payment-methods', 'paymentMethods', PaymentMethod.fromJson);

  /// The payment methods of the project [projectId] an entry may choose, as the API offers them (AC-40.1): Add entry's, as the web's is (redix-api findings
  /// row 616).
  PaymentMethods.offered(Session session, this.projectId) : super(session, '/projects/$projectId/payment-methods/offered', 'paymentMethods', PaymentMethod.fromJson);

  /// The project these payment methods belong to.
  final String projectId;

  /// Adds a payment method named [name] at the end of the list, paying from the accounts [accountIds] (redix-app #109). A name the naming rule refuses, then no account
  /// ticked while the project [holdsAccounts], is refused here first, as the API refuses it (redix-api #107 R2).
  Future<String> add(String name, Set<String> accountIds, {required bool holdsAccounts}) async {
    final refusal = _refusalOf(name, accountIds, holdsAccounts);
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/payment-methods', {'name': name, 'accountIds': accountIds.toList()});
  }

  /// Names [method] [name], paying from the accounts [accountIds], refused here first as [add] is.
  Future<String> rename(PaymentMethod method, String name, Set<String> accountIds, {required bool holdsAccounts}) async {
    final refusal = _refusalOf(name, accountIds, holdsAccounts);
    return refusal.isNotEmpty ? refusal : await put('/projects/$projectId/payment-methods/${method.id}', {'name': name, 'accountIds': accountIds.toList()});
  }

  /// Why a method named [name] paying from [accountIds] cannot be kept, as the API answers it: invalidName, then paysFromNothing for no account while the project
  /// [holdsAccounts] (redix-app #109 R10); empty when it can.
  static String _refusalOf(String name, Set<String> accountIds, bool holdsAccounts) {
    if (!isNamed(name)) {
      return WordKey.paymentMethodsInvalidName;
    }
    return accountIds.isEmpty && holdsAccounts ? WordKey.paymentMethodsPaysFromNothing : '';
  }

  /// Takes [method] out of entry; it stays on the entries that used it.
  Future<String> disable(PaymentMethod method) => change('/projects/$projectId/payment-methods/${method.id}/disable', {});

  /// Brings the disabled [method] back into entry.
  Future<String> enable(PaymentMethod method) => change('/projects/$projectId/payment-methods/${method.id}/enable', {});

  /// Deletes [method]; one an expense was paid with is refused, and can be disabled instead.
  Future<String> delete(PaymentMethod method) => deleteAt('/projects/$projectId/payment-methods/${method.id}');
}

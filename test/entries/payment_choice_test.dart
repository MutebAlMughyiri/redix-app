// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/account.dart';
import 'package:redix/entries/payment_choice.dart';
import 'package:redix/payment_methods/payment_method.dart';

Account account(String id, {bool isActive = true}) => Account.fromJson({
  'id': id,
  'type': 'bank',
  'name': id,
  'balance': 0,
  'custodianId': '',
  'custodianName': '',
  'isMine': false,
  'isActive': isActive,
  'isUsed': false,
});

void main() {
  final accounts = [account('bank'), account('safe'), account('closed', isActive: false)];
  final offered = [PaymentMethod.fromJson({'id': 'card', 'name': 'شبكة', 'isActive': true, 'accountIds': ['bank']})];

  test('redix-app #109: a method on offer takes the active accounts it pays from alone', () {
    final choice = PaymentChoice()..paymentMethodId = 'card';

    expect([for (final account in choice.offeredIn(accounts, offered)) account.id], ['bank']);
  });

  test('findings row 616: a method the API no longer offers, which a changed entry holds, takes every active account, as the web\'s Add entry does', () {
    final choice = PaymentChoice()..paymentMethodId = 'disabled-since';

    expect([for (final account in choice.offeredIn(accounts, offered)) account.id], ['bank', 'safe']);
  });
}

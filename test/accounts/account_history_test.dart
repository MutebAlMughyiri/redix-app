// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/account_history.dart';
import 'package:redix/format/number_format.dart';
import 'package:redix/projects/project.dart';
import 'package:redix/words/words.dart';

import '../app_harness.dart';

void main() {
  final words = Words({'history.custodianChanged': '{0} is now held by {1}', 'accounts.noCustodian': 'nobody', 'history.transfer': '{0} moved from {1} to {2}',
    'history.entryOut': '{0} of {1} left {2}', 'entries.contractorPayments': 'A contractor payment'});

  AccountHistoryLine custodianLine(String custodian) => AccountHistoryLine.fromJson(FakeApi().addHistoryLine('project-0', 'custodianChanged', account: 'كاش مع B', custodian: custodian));

  test('redix-app #89: a custodian line names the account and who holds it now', () {
    expect(custodianLine('B').textIn(words, Project.none()), 'كاش مع B is now held by B');
  });

  test('redix-app #89: a custodian line whose account nobody holds now says so', () {
    expect(custodianLine('').textIn(words, Project.none()), 'كاش مع B is now held by nobody');
  });

  test('redix-api findings row 727: a line that is no entry\'s carries no entry kind, and it still reads', () {
    final transfer = FakeApi().addHistoryLine('project-0', 'transfer', account: 'البنك', otherAccount: 'كاش مع B', amount: 500);
    expect(transfer.containsKey('entryKind'), isFalse);
    expect(AccountHistoryLine.fromJson(transfer).textIn(words, Project.none()), '${formatMoney(500)} moved from البنك to كاش مع B');
  });

  test('redix-api findings row 727: an entry\'s line says its entry\'s kind', () {
    final entry = FakeApi().addHistoryLine('project-0', 'entryOut', account: 'البنك', amount: 300, entryKind: 'contractorPayment');
    expect(AccountHistoryLine.fromJson(entry).textIn(words, Project.none()), 'A contractor payment of ${formatMoney(300)} left البنك');
  });
}

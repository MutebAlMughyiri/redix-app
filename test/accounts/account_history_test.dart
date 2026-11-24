// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/accounts/account_history.dart';
import 'package:redix/projects/project.dart';
import 'package:redix/words/words.dart';

import '../app_harness.dart';

void main() {
  final words = Words({'history.custodianChanged': '{0} is now held by {1}', 'accounts.noCustodian': 'nobody'});

  AccountHistoryLine custodianLine(String custodian) => AccountHistoryLine.fromJson(FakeApi().addHistoryLine('project-0', 'custodianChanged', account: 'كاش مع B', custodian: custodian));

  test('redix-app #89: a custodian line names the account and who holds it now', () {
    expect(custodianLine('B').textIn(words, Project.none()), 'كاش مع B is now held by B');
  });

  test('redix-app #89: a custodian line whose account nobody holds now says so', () {
    expect(custodianLine('').textIn(words, Project.none()), 'كاش مع B is now held by nobody');
  });
}

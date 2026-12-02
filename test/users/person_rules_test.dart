// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/users/person_rules.dart';

/// redix-api #107 R2: a person's details as the API's users rules keep them, each rule passing what the API takes and refusing what it refuses, with its code.
void main() {
  setUp(() => config.apply({'personNameMaxLength': '10', 'mobileMaxLength': '12', 'emailMaxLength': '20', 'roleNameMaxLength': '6'}));
  tearDown(() => config.apply({}));

  test('UC-007, redix-api #190 D12: a name and a mobile the API keeps pass, Arabic digits, no name and no mobile among them', () {
    expect(refusalOfDetails('سارة', '0500000000'), '');
    expect(refusalOfDetails(' سارة ', '+٩٦٦٥٠٠'), '');
    expect(refusalOfDetails('سارة', ''), '');
    expect(refusalOfDetails('  ', '0500000000'), '');
  });

  test('UC-007: a name longer than personNameMaxLength is invalidName', () {
    expect(refusalOfDetails('سارة محمد العتيبي', '0500000000'), 'invalidName');
  });

  test('UC-007: a mobile with anything but digits after one plus, or longer than mobileMaxLength, is invalidMobile', () {
    expect(refusalOfDetails('سارة', '05-000'), 'invalidMobile');
    expect(refusalOfDetails('سارة', '++9665'), 'invalidMobile');
    expect(refusalOfDetails('سارة', '0500000000123'), 'invalidMobile');
  });

  test('redix-api #127: an address passes, trimmed', () {
    expect(refusalOfEmail('sara@example.com'), '');
    expect(refusalOfEmail(' sara@example.com '), '');
  });

  test('redix-api #127, AC-55.1: no email, no single @, a space, or one longer than emailMaxLength is emailInvalid', () {
    for (final email in ['', 'sara', 'sara@a@b', 'sara@ex ample.com', 'averyveryverylong@example.com']) {
      expect(refusalOfEmail(email), 'emailInvalid', reason: email);
    }
  });

  test('redix-api #190 R16: an email or a mobile may sign in, Arabic digits among them; nothing else may', () {
    for (final login in ['sara@example.com', ' sara@example.com ', '0500000000', '+٩٦٦٥٠٠', ' ٠٥٠ ']) {
      expect(isLogin(login), isTrue, reason: login);
    }
    for (final login in ['', ' ', 'sara', '05-000', 'averyveryverylong@example.com']) {
      expect(isLogin(login), isFalse, reason: login);
    }
  });

  test('redix-api #190 R16: a login is sent trimmed, its digits Western; a mobile is told from an email', () {
    expect(loginAsSent(' +٩٦٦٥٠٠ '), '+966500');
    expect(loginAsSent(' sara@example.com '), 'sara@example.com');
    expect((isMobile('٠٥٠'), isMobile('sara@example.com'), isMobile('')), (true, false, false));
  });

  test('redix-api #190 D12: an email standing for the name is not shown beside it', () {
    expect(emailBeside('sara@example.com', 'sara@example.com'), '');
    expect(emailBeside('سارة', 'sara@example.com'), 'sara@example.com');
  });

  test('the owner, 9 Nov 2026: a role name up to roleNameMaxLength, or none, passes; a longer one is invalidRoleName', () {
    expect(refusalOfRoleName('محاسب'), '');
    expect(refusalOfRoleName(''), '');
    expect(refusalOfRoleName('مشرف ميداني'), 'invalidRoleName');
  });
}

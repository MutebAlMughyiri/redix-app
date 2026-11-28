// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/users/person_rules.dart';

/// redix-api #107 R2: a person's details as the API's users rules keep them, each rule passing what the API takes and refusing what it refuses, with its code.
void main() {
  setUp(() => config.apply({'personNameMaxLength': '10', 'usernameMaxLength': '8', 'mobileMaxLength': '12', 'emailMaxLength': '20', 'roleNameMaxLength': '6', 'passwordMinimumLength': '8'}));
  tearDown(() => config.apply({}));

  test('UC-007: a name and a mobile the API keeps pass, Arabic digits and no mobile among them', () {
    expect(refusalOfDetails('سارة', '0500000000'), '');
    expect(refusalOfDetails(' سارة ', '+٩٦٦٥٠٠'), '');
    expect(refusalOfDetails('سارة', ''), '');
  });

  test('UC-007: a name empty or longer than personNameMaxLength is invalidName', () {
    expect(refusalOfDetails('  ', '0500000000'), 'invalidName');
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

  test('UC-003: a password of passwordMinimumLength with a letter and a digit keeps the policy', () {
    expect(keepsPasswordPolicy('Temporary-1', 'sara'), isTrue);
    expect(keepsPasswordPolicy('كلمةسر12', 'sara'), isTrue);
  });

  test('UC-003: a shorter password, one without a letter or a digit, or the username in any case does not', () {
    expect(keepsPasswordPolicy('Short-1', 'sara'), isFalse);
    expect(keepsPasswordPolicy('NoDigitsHere', 'sara'), isFalse);
    expect(keepsPasswordPolicy('1234567890', 'sara'), isFalse);
    expect(keepsPasswordPolicy('Sara1234', ' sara1234 '), isFalse);
  });

  test('UC-003: before the config was ever read no length is asked, only a letter and a digit', () {
    config.apply({});

    expect(keepsPasswordPolicy('a1', 'sara'), isTrue);
  });

  test("UC-007: a new person is refused in the API's order: the username, the password, then the details", () {
    expect(refusalOfNewPerson('سارة', 'sara', '0500000000', 'Temporary-1'), '');
    expect(refusalOfNewPerson('', ' ', '05-0', 'weak'), 'invalidUsername');
    expect(refusalOfNewPerson('سارة', 'sara.alotaibi', '0500000000', 'Temporary-1'), 'invalidUsername');
    expect(refusalOfNewPerson('', 'sara', '05-0', 'weak'), 'weakPassword');
    expect(refusalOfNewPerson('', 'sara', '0500000000', 'Temporary-1'), 'invalidName');
  });

  test('the owner, 9 Nov 2026: a role name up to roleNameMaxLength, or none, passes; a longer one is invalidRoleName', () {
    expect(refusalOfRoleName('محاسب'), '');
    expect(refusalOfRoleName(''), '');
    expect(refusalOfRoleName('مشرف ميداني'), 'invalidRoleName');
  });
}

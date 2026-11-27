// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/format/number_format.dart';

/// redix-api #107 R2: an amount as the API's IsAcceptableMoney takes one typed, its sign each check's own.
void main() {
  test('an amount with at most two decimals, in either digits, with thousands separators or trailing zeros, is money', () {
    for (final typed in ['6000', '1,250.5', '1,250.50', '0.75', '-136', '٣٤٬٠٠٠', '١٢٫٥', '12.500', ' 12 ']) {
      expect(isMoney(typed), isTrue, reason: typed);
    }
  });

  test('no number, or more than two decimals once trailing zeros are dropped, is not money', () {
    for (final typed in ['', 'كثير', '12.345', '0.001', '١٢٫٣٤٥', '1.2.3']) {
      expect(isMoney(typed), isFalse, reason: typed);
    }
  });
}

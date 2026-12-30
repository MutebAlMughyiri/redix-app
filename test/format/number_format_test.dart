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

  test('the owner, 28 Dec 2026: a number that is not a percent shows two decimals, grouped, and a negative one with its sign', () {
    expect([formatNumber(1234.5), formatNumber(50), formatNumber(0.005), formatNumber(-12.345)], ['1,234.50', '50.00', '0.01', '-12.35']);
  });

  test('the owner, 28 Dec 2026: money shows two decimals and never more, a negative in brackets', () {
    expect([formatMoney(380), formatMoney(-120.4), formatMoney(19000.126)], ['380.00', '(120.40)', '19,000.13']);
  });

  test('NFR-04, redix-api findings row 724: a number below zero that rounds to nothing shows 0.00, and one that rounds to a cent keeps its sign', () {
    expect([formatNumber(-0.004), formatNumber(-0.005), formatNumber(-0.0049)], ['0.00', '-0.01', '0.00']);
  });

  test('NFR-04, redix-api findings row 724: money below zero that rounds to nothing shows 0.00, never (0.00), and a cent below zero is in brackets', () {
    expect([formatMoney(-0.004), formatMoney(-0.005), formatMoney(-0.0049)], ['0.00', '(0.01)', '0.00']);
  });

  test("the owner, 28 Dec 2026: a partner's share or the profit rate keeps ten decimals, a whole one too", () {
    expect([formatShare(100), formatShare(33.33333333333), formatShare(-100)], ['100.0000000000%', '33.3333333333%', '-100.0000000000%']);
  });
}

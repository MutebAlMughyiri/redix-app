// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/structure/item_column.dart';

/// FR-41, redix-api #107 R2: a column takes a value as the API's structure.Accepts does.
void main() {
  ItemColumn columnOf(String dataType) => ItemColumn.fromJson({
    'id': 'column-0',
    'key': 'custom.area',
    'name': 'المساحة',
    'dataType': dataType,
    'isCore': false,
    'isCustom': true,
    'isRequired': false,
    'showInReports': true,
    'isEntryField': false,
    'choices': <Map<String, Object>>[],
  });

  tearDown(() => config.apply({}));

  test('a number or an amount column takes a value not below zero with at most two decimals, in either digits', () {
    for (final dataType in ['number', 'amount']) {
      expect(columnOf(dataType).accepts('125.5'), isTrue, reason: dataType);
      expect(columnOf(dataType).accepts('١٢٥'), isTrue, reason: dataType);
      expect(columnOf(dataType).accepts('0'), isTrue, reason: dataType);
    }
  });

  test('a number or an amount column refuses a value below zero, with more than two decimals, or no number', () {
    for (final dataType in ['number', 'amount']) {
      expect(columnOf(dataType).accepts('-5'), isFalse, reason: dataType);
      expect(columnOf(dataType).accepts('12.345'), isFalse, reason: dataType);
      expect(columnOf(dataType).accepts('كبير'), isFalse, reason: dataType);
    }
  });

  test("a text column takes a value up to the API's columnValueMaxLength, and refuses a longer one", () {
    config.apply({'columnValueMaxLength': '5'});

    expect(columnOf('text').accepts('أحمر'), isTrue);
    expect(columnOf('text').accepts('أحمر داكن'), isFalse);
  });
}

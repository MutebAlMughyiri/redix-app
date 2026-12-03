// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/structure/project_list.dart';
import 'package:redix/structure/set_column.dart';

import '../app_harness.dart';

/// FR-41, redix-api #107 R2, #193: a column takes a value as the API's structure.Accepts does, and offers the choices of its list that are not stopped.
void main() {
  SetColumn columnOf(String holds, {List<Map<String, Object>> choices = const []}) => SetColumn.fromJson({
    'id': 'column-0',
    'key': 'custom.area',
    'name': 'المساحة',
    'holds': holds,
    'isRequired': false,
    'showInReports': true,
    'choices': choices,
  });

  tearDown(() => config.apply({}));

  test('a number or a money column takes a value not below zero with at most two decimals, in either digits', () {
    for (final holds in ['number', 'money']) {
      expect(columnOf(holds).accepts('125.5'), isTrue, reason: holds);
      expect(columnOf(holds).accepts('١٢٥'), isTrue, reason: holds);
      expect(columnOf(holds).accepts('0'), isTrue, reason: holds);
    }
  });

  test('a number or a money column refuses a value below zero, with more than two decimals, or no number', () {
    for (final holds in ['number', 'money']) {
      expect(columnOf(holds).accepts('-5'), isFalse, reason: holds);
      expect(columnOf(holds).accepts('12.345'), isFalse, reason: holds);
      expect(columnOf(holds).accepts('كبير'), isFalse, reason: holds);
    }
  });

  test("a text column takes a value up to the API's columnValueMaxLength, and refuses a longer one", () {
    config.apply({'columnValueMaxLength': '5'});

    expect(columnOf('text').accepts('أحمر'), isTrue);
    expect(columnOf('text').accepts('أحمر داكن'), isFalse);
  });

  test('redix-api #193 R7, R8: the date and the amount alone are fixed, and a value is what a set may hold more than once', () {
    expect([for (final holds in ColumnHolds.values) if (holds.isFixed) holds], [ColumnHolds.entryDate, ColumnHolds.entryAmount]);
    expect([for (final holds in ColumnHolds.values) if (holds.isValue) holds], [ColumnHolds.text, ColumnHolds.number, ColumnHolds.money, ColumnHolds.date, ColumnHolds.list]);
  });

  test('redix-api #193 D4: a new entry is offered no stopped choice, and one that chose it keeps it', () {
    final column = columnOf('list', choices: [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-west', 'غرب', isOffered: false)]);

    expect([for (final choice in column.offeredTo('')) choice.name], ['شرق']);
    expect([for (final choice in column.offeredTo('choice-west')) choice.name], ['شرق', 'غرب']);
  });

  test('redix-api #193 R16: the sign is that of the choice made in the list that gives signs; none when nothing was chosen', () {
    final columns = [
      columnOf('text'),
      columnOf('list', choices: [FakeApi.choice('choice-add', 'إضافة مبلغ', sign: 'plus'), FakeApi.choice('choice-take', 'سحب مبلغ', sign: 'minus')]),
    ];

    expect(SetColumn.signOf(columns, {'custom.area': 'choice-take'}), ChoiceSign.minus);
    expect(SetColumn.signOf(columns, {}), ChoiceSign.none);
  });
}

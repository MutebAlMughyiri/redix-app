// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/entries/entry_tables.dart';
import 'package:redix/structure/project_column.dart';

import '../app_harness.dart';

/// FR-41, redix-api #107 R2, #196: a column of the project takes a value as the API's structure.Accepts does, offers its choices that are not stopped, and is
/// required where its table says.
void main() {
  ProjectColumn columnOf(String holds, {List<Map<String, Object>> choices = const []}) => ProjectColumn.fromJson({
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

  test('redix-api #196 R7, R8: the date, the description, the movement type, the account and the amount alone are fixed, all but the description always required, and a value is what a project may hold more than once', () {
    expect([for (final holds in ColumnHolds.values) if (holds.isFixed) holds], unorderedEquals([ColumnHolds.entryDate, ColumnHolds.description, ColumnHolds.movement, ColumnHolds.account, ColumnHolds.entryAmount]));
    expect([for (final holds in ColumnHolds.values) if (holds.isAlwaysRequired) holds], unorderedEquals([ColumnHolds.entryDate, ColumnHolds.movement, ColumnHolds.account, ColumnHolds.entryAmount]));
    expect([for (final holds in ColumnHolds.values) if (holds.isValue) holds], [ColumnHolds.text, ColumnHolds.number, ColumnHolds.money, ColumnHolds.date, ColumnHolds.list]);
  });

  test('redix-api #193 D4: a new entry is offered no stopped choice, and one that chose it keeps it', () {
    final column = columnOf('list', choices: [FakeApi.choice('choice-east', 'شرق'), FakeApi.choice('choice-west', 'غرب', isOffered: false)]);

    expect([for (final choice in column.offeredTo('')) choice.name], ['شرق']);
    expect([for (final choice in column.offeredTo('choice-west')) choice.name], ['شرق', 'غرب']);
  });

  test('redix-api #196 R8: an entry table requires the columns it names, marked on their fields, and no other', () {
    final table = EntryTable.fromJson({'id': 'table-0', 'kind': 'table', 'name': 'الحفر', 'columnKeys': ['custom.area', 'description'], 'requiredKeys': ['custom.area']}, itemId: 'item-0', itemName: 'الحفر', isRevenue: false);
    final area = columnOf('number');
    final note = ProjectColumn.fromJson({'id': 'column-1', 'key': 'description', 'name': 'الوصف', 'holds': 'description', 'showInReports': true, 'choices': <Object>[]});

    expect((table.requires(area), table.labelOf(area)), (true, 'المساحة *'));
    expect((table.requires(note), table.labelOf(note)), (false, 'الوصف'));
  });
}

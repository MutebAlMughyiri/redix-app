// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';

import '../format/number_format.dart';
import '../naming.dart';
import 'item_tables.dart';
import 'project_column.dart';
import 'ticked_column.dart';

/// A table as its dialog has it typed (redix-api #196 R3, R5, R8): its name, the item's while it is empty (R30); a contract's contractor and value; and which of the
/// project's columns it ticks, each required or not. The five fixed columns are in every table and the four besides the description required (R7), whatever is typed.
class TypedTable {
  /// A new table, ticking [ticks], what the last table of its kind ticks (G10, G11).
  TypedTable.first(List<TickedColumn> ticks) : isContract = false, _held = const {}, _ticks = {for (final tick in ticks) tick.columnId: tick.isRequired};

  /// The table [table] of an item, to change it.
  TypedTable.of(ItemTable table)
    : isContract = table.kind == ItemTableKind.contract,
      isOpenValue = table.contract.isOpenValue,
      contractorName = table.contract.supplierName,
      _held = {for (final tick in table.ticks) tick.columnId: tick.isRequired},
      _ticks = {for (final tick in table.ticks) tick.columnId: tick.isRequired} {
    name.text = table.kind == ItemTableKind.table ? table.name : '';
    value.text = table.contract.value == 0 ? '' : formatPlain(table.contract.value);
  }

  /// Its name; empty for one shown as its item (R30).
  final name = TextEditingController();

  /// A contract's value.
  final value = TextEditingController();

  /// Whether it is a contract.
  bool isContract;

  /// Whether a contract's payments only add up.
  bool isOpenValue = false;

  /// The contractor chosen; empty keeps the one a contract has.
  String contractorId = '';

  /// The name of a contract's contractor.
  String contractorName = '';

  /// The columns it ticked before it was typed, by id, each required or not; none for a new one.
  final Map<String, bool> _held;

  /// The columns it ticks, by id, each required or not.
  final Map<String, bool> _ticks;

  /// Whether it has [column]: a fixed one always (R7).
  bool has(ProjectColumn column) => column.holds.isFixed || _ticks.containsKey(column.id);

  /// Whether its entries must give [column]: the four fixed besides the description always (R8).
  bool requires(ProjectColumn column) => column.holds.isAlwaysRequired || (_ticks[column.id] ?? false);

  /// Ticks [column] in it, or not; a column taken out is no longer required.
  void tick(ProjectColumn column, {required bool isIn}) {
    if (isIn) {
      _ticks[column.id] = false;
    } else {
      _ticks.remove(column.id);
    }
  }

  /// Makes [column], which it has, required, or not.
  void require(ProjectColumn column, {required bool isRequired}) => _ticks[column.id] = isRequired;

  /// The value columns of [columns] it ticked and ticks no more, whose values its entries lose once saved (G1).
  Iterable<ProjectColumn> untickedValues(List<ProjectColumn> columns) =>
      columns.where((column) => column.holds.isValue && _held.containsKey(column.id) && !_ticks.containsKey(column.id));

  /// The word key of what stops it as it stands, as the API's refusal answers it (redix-api #107 R2); empty when nothing does.
  String get refusal {
    if (isContract && !isOpenValue && (!isMoney(value.text) || parseNumber(value.text) <= 0)) {
      return 'categories.invalidValue';
    }
    return name.text.trim().isNotEmpty && !isNamed(name.text) ? 'categories.invalidName' : '';
  }

  /// It as the API takes it, ticking those of the project's [columns] it has, in their order.
  Map<String, Object> bodyOf(List<ProjectColumn> columns) => {
    'name': name.text,
    'columns': [for (final column in columns.where(has)) TickedColumn(column.id, isRequired: requires(column)).body],
    if (isContract) ...{
      'isContract': true,
      if (contractorId.isNotEmpty) 'supplierId': contractorId,
      'isOpenValue': isOpenValue,
      if (!isOpenValue) 'value': parseNumber(value.text),
    },
  };

  /// Frees its fields.
  void dispose() {
    name.dispose();
    value.dispose();
  }
}

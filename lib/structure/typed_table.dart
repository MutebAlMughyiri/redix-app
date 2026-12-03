// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';

import '../format/number_format.dart';
import '../naming.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_tables.dart';

/// A table as its form has it typed (redix-api #193, R21 to R24): its name and columns, or, ticked a contract, its contractor and value in place of its name.
class TypedTable {
  /// A new table of an item of [type], on the column set of [sets] offered first (D25).
  TypedTable.first(ColumnSets sets, ItemType type) : isContract = false, setId = sets.firstFor(type, isContract: false);

  /// The table [table] of an item, to change it.
  TypedTable.of(ItemTable table)
    : isContract = table.kind == ItemTableKind.contract,
      isOpenValue = table.contract.isOpenValue,
      contractorName = table.contract.supplierName,
      setId = table.setId {
    name.text = isContract ? '' : table.name;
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

  /// Its column set; empty while the project has none (R44).
  String setId;

  /// Ticks it a contract of an item of [type], or not, on the set of [sets] such a table is offered first.
  void tick(ColumnSets sets, ItemType type, {required bool isContract}) {
    this.isContract = isContract;
    setId = sets.firstFor(type, isContract: isContract);
  }

  /// The word key of what stops it as it stands, as the API's refusal answers it (redix-api #107 R2); empty when nothing does.
  String get refusal {
    if (isContract && !isOpenValue && (!isMoney(value.text) || parseNumber(value.text) <= 0)) {
      return 'categories.invalidValue';
    }
    if (!isContract && name.text.trim().isNotEmpty && !isNamed(name.text)) {
      return 'categories.invalidName';
    }
    return setId.isEmpty ? 'categories.setNeeded' : '';
  }

  /// It as the API takes it.
  Map<String, Object> get body => {
    'setId': setId,
    if (isContract) ...{
      'isContract': true,
      if (contractorId.isNotEmpty) 'supplierId': contractorId,
      'isOpenValue': isOpenValue,
      if (!isOpenValue) 'value': parseNumber(value.text),
    } else
      'name': name.text,
  };

  /// Frees its fields.
  void dispose() {
    name.dispose();
    value.dispose();
  }
}

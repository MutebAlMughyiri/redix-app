// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../format/parts_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project_file_owner.dart';

/// One refusal of a project file's load, as the API answers it (UC-071, AC-57.5): where it is by the file's own names and the row's place, whose rule refused it, and why.
class ProjectFileRefusal {
  /// The refusal the API describes in [json].
  ProjectFileRefusal.fromJson(Map<String, dynamic> json)
    : category = json['category'] as String,
      item = json['item'] as String,
      table = json['table'] as String,
      row = json['row'] as int,
      owner = ProjectFileOwner.values.byName(json['owner'] as String),
      code = json['code'] as String,
      value = json['value'] as String,
      column = json['column'] as String;

  /// The file's category; empty when the refusal is not inside one.
  final String category;

  /// The file's item; empty when the refusal is not inside one.
  final String item;

  /// The file's table; empty when the refusal is not inside one.
  final String table;

  /// The row's place in its table, counted from 1 as the sheet's «#» counts it; 0 for the part itself.
  final int row;

  /// Whose rule refused it.
  final ProjectFileOwner owner;

  /// Its code.
  final String code;

  /// The value it names, an account's or a choice's; empty when it names none.
  final String value;

  /// The name of the column it names; empty when it names none.
  final String column;

  /// Where it is, as the file and its workbook name it: the category, the item, the table and «#» with the row's place (redix-api #132, the Refused screen).
  String get place => partsLine([category, item, table, if (row > 0) '#$row']);

  /// Why, in [words]: its owner's word for its code, with the value and the column it names in its places.
  String reasonIn(Words words) => words.text('${owner.wordPrefix}.$code').fill([value, column]);
}

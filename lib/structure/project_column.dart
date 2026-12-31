// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api.dart';
import 'column_holds.dart';

/// One choice of a list column: its id, which an entry keeps, its name, and whether an entry is still offered it (redix-api #196, D4).
class ColumnChoice {
  /// The choice the API describes in [json].
  ColumnChoice.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      isOffered = json['isOffered'] as bool;

  /// The choice's id: what an entry's value holds once it is chosen.
  final String id;

  /// The choice's name, as it was typed.
  final String name;

  /// False once stopped: entry no longer offers it, and what chose it keeps it.
  final bool isOffered;
}

/// A column (العمود) of the project, made once on Columns and ticked by its tables (redix-api #196, R2, R3), as the API answers it. Whether an entry must give it is
/// each table's own (R8). The rules live in the API; the app only draws what it is told.
class ProjectColumn {
  /// The column the API describes in [json].
  ProjectColumn.fromJson(Map<String, dynamic> json)
    : this._(
        json['id'] as String,
        json['key'] as String,
        json['name'] as String,
        ColumnHolds.values.byName(json['holds'] as String),
        [for (final choice in json.list('choices')) ColumnChoice.fromJson(choice as Map<String, dynamic>)],
      );

  ProjectColumn._(this.id, this.key, this.name, this.holds, this.choices);

  /// What a toggle keeps when it is on (redix-api #211 D9).
  static const on = 'true';

  /// The column's id.
  final String id;

  /// What names this column in an entry's values.
  final String key;

  /// The column's name, the same in every table (D5).
  final String name;

  /// What it holds, which never changes (D6).
  final ColumnHolds holds;

  /// A list column's choices, a stopped one included, in order; empty for any other.
  final List<ColumnChoice> choices;

  /// The choices an entry is offered, its own [chosen] one among them though it is stopped (redix-api #193, D4).
  List<ColumnChoice> offeredTo(String chosen) => choices.where((choice) => choice.isOffered || choice.id == chosen).toList();}

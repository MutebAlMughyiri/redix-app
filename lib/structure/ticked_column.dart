// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// A column of the project a table ticks, as the API names it (redix-api #196 R3, R8): the column, and whether the table's entries must give it.
class TickedColumn {
  /// The tick the API describes in [json].
  TickedColumn.fromJson(Map<String, dynamic> json) : columnId = json['columnId'] as String, isRequired = json['isRequired'] as bool;

  /// The column [columnId] ticked, required when [isRequired].
  const TickedColumn(this.columnId, {required this.isRequired});

  /// The ticks the API lists in [json].
  static List<TickedColumn> listOf(List<dynamic> json) => [for (final tick in json) TickedColumn.fromJson(tick as Map<String, dynamic>)];

  /// The column's id.
  final String columnId;

  /// Whether an entry in the table must give it.
  final bool isRequired;

  /// It as the API takes it.
  Map<String, Object> get body => {'columnId': columnId, 'isRequired': isRequired};
}

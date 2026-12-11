// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// «نوع الحركة» (redix-api #211 D8): whether an entry adds its amount to its table or takes it out, each as the API names it and knowing its word. It moves the
/// amount's sign only through its column's action, on at [minus] (R12).
enum MovementType {
  /// Not chosen: a new entry starts so, and a table that does not ask it keeps it so.
  none(''),

  /// «إضافة مبلغ».
  plus('movement.plus'),

  /// «سحب مبلغ».
  minus('movement.minus');

  const MovementType(this.wordKey);

  /// The two an entry chooses between.
  static const choices = [plus, minus];

  /// The key of the word that names it.
  final String wordKey;
}

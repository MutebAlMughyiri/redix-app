// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// «نوع الحركة» (redix-api #211 D8): whether an entry adds its amount to its table or takes it out, each as the API names it and knowing its word. At [minus] it
/// counts the amount below zero (findings row 517).
enum MovementType {
  /// Not chosen, «بدون»: a new entry starts so, a table that does not ask it keeps it so, and one that does not require it offers it (findings row 517).
  none(WordKey.expensesNone),

  /// «إضافة مبلغ».
  plus(WordKey.movementPlus),

  /// «سحب مبلغ».
  minus(WordKey.movementMinus);

  const MovementType(this.wordKey);

  /// The two an entry chooses between.
  static const choices = [plus, minus];

  /// The key of the word that names it.
  final String wordKey;
}

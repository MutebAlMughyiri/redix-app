// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// «نوع الحركة» (redix-api #193, R47): whether an entry adds its amount to its table or takes it out, each as the API names it and knowing its word.
enum MovementType {
  /// Not chosen yet: a new entry starts so.
  none(''),

  /// «إضافة مبلغ».
  plus('movement.plus'),

  /// «سحب مبلغ».
  minus('movement.minus');

  const MovementType(this.wordKey);

  /// The movement of an entry whose amount is kept as [kept]: below zero it took money out (R50).
  factory MovementType.of(double kept) => kept < 0 ? minus : plus;

  /// The two an entry chooses between.
  static const choices = [plus, minus];

  /// The key of the word that names it.
  final String wordKey;

  /// [amount], typed above zero, as it is kept: below zero when it is taken out (R48).
  double kept(double amount) => this == minus ? -amount : amount;
}

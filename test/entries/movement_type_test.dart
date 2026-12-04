// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/movement_type.dart';

/// redix-api #193 R47, R48, R50: an entry's movement type, read from the amount it keeps, and the amount it keeps from the one typed.
void main() {
  test('money added keeps its amount, money taken out keeps it below zero', () {
    expect((MovementType.plus.kept(100), MovementType.minus.kept(100)), (100, -100));
  });

  test('what an entry keeps says its movement type: below zero was taken out', () {
    expect((MovementType.of(100), MovementType.of(-100)), (MovementType.plus, MovementType.minus));
  });

  test('a person chooses between the two alone', () {
    expect(MovementType.choices, [MovementType.plus, MovementType.minus]);
  });
}

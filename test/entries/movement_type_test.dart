// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/entries/movement_type.dart';

/// redix-api #211 D8: an entry's movement type, which it keeps in its own place.
void main() {
  test('a person chooses between the two alone', () {
    expect(MovementType.choices, [MovementType.plus, MovementType.minus]);
  });
}

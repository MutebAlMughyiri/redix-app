// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'year_chips.dart';

/// The first and the last day of the quarter [date] falls in (AC-32.2).
(DateTime, DateTime) quarterOf(DateTime date) {
  final start = DateTime(date.year, (date.month - 1) ~/ 3 * 3 + 1);
  return (start, DateTime(start.year, start.month + 3, 0));
}

/// The quarters of a year, the year chosen as chips from [firstYear] to this one: a quarter chosen fills the period with its first and last day, and shows
/// chosen while it is the period (the owner, 28 Dec 2026, redix-app #113).
class QuarterPicker extends StatelessWidget {
  /// The quarters of [year] against [period], from [firstYear], answering [onYear] with the year chosen and [onQuarter] with the quarter chosen.
  const QuarterPicker({super.key, required this.year, required this.period, required this.firstYear, required this.onYear, required this.onQuarter});

  /// The choice of the quarter [number], 1 to 4.
  static Key quarterKey(int number) => Key('quarter.q$number');

  /// The year whose quarters are offered.
  final int year;

  /// The period shown: its first and its last day.
  final (DateTime, DateTime) period;

  /// The earliest year offered.
  final int firstYear;

  /// Called with the year chosen.
  final ValueChanged<int> onYear;

  /// Called with the first and the last day of the quarter chosen.
  final ValueChanged<(DateTime, DateTime)> onQuarter;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        YearChips(year: year, firstYear: firstYear, onChanged: onYear),
        Wrap(
          spacing: 8,
          children: [
            for (var quarter = 1; quarter <= 4; quarter++)
              ChoiceChip(
                key: quarterKey(quarter),
                label: Text(words.text('vat.q$quarter'), key: quarterKey(quarter).label),
                selected: quarterOf(DateTime(year, quarter * 3 - 2)) == period,
                onSelected: (_) => onQuarter(quarterOf(DateTime(year, quarter * 3 - 2))),
              ),
          ],
        ),
      ],
    );
  }
}

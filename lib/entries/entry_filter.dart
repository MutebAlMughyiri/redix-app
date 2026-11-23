// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'entry_kind.dart';
import 'entry_status.dart';

/// What the search of a project's entries asks the API to keep (redix-app #84, #104): every filter set must hold, and a filter left empty keeps everything.
class EntryFilter {
  /// Where an entry may stand, in the order the filter offers them (findings row 409).
  static const statuses = [EntryStatus.pendingApproval, EntryStatus.approved, EntryStatus.rejected, EntryStatus.draft];

  /// The period that keeps every date.
  static final anyTime = DateTimeRange(start: DateTime(2000), end: DateTime(2100));

  /// What was typed, which the API matches against the item, the supplier or contractor, who entered it, an old bill's number and the amount.
  var text = '';

  /// True to keep only the signed-in user's own: off as the screen opens, so everyone's entries show (the owner, 12 Nov 2026).
  var onlyMine = false;

  /// The kinds kept; none chosen keeps every kind.
  final chosenKinds = <EntryKind>{};

  /// Where the kept entries stand; none chosen keeps any.
  final chosenStatuses = <EntryStatus>{};

  /// The days kept, both ends included.
  var period = anyTime;

  /// The «رقم القيد» kept, the one entry with that number (redix-api #128, D4); 0 for any.
  var number = 0;

  /// True once a period is chosen.
  bool get hasPeriod => period != anyTime;

  /// True once a «رقم القيد» is chosen.
  bool get hasNumber => number > 0;

  /// True while a kind, a status, a period or a «رقم القيد» narrows what shows: what the clear chip under the search line clears.
  bool get isNarrowed => chosenKinds.isNotEmpty || chosenStatuses.isNotEmpty || hasPeriod || hasNumber;

  /// Clears the kinds, the statuses, the period and the «رقم القيد». What was typed stays, as the search line still shows it, and so does whose entries show.
  void clear() {
    chosenKinds.clear();
    chosenStatuses.clear();
    period = anyTime;
    number = 0;
  }
}

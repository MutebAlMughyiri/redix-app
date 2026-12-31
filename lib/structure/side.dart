// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/permission.dart';

/// The side of the summary an item is on (FR-38), as the API names it (redix-api #193 R21, #226 D0).
enum Side {
  /// What is spent.
  expenses(Permission.recordEntries),

  /// What comes in.
  revenue(Permission.recordRevenue),

  /// The partners' money, رأس المال and توزيعات الأرباح, the two items built into every project and nothing else.
  partnersEquity(Permission.recordPartnersEquity);

  const Side(this.recordedWith);

  /// The permission entering into a table on this side needs (BR-30, redix-api #226 D9), which a report screen's «إضافة قيد» names when it is gray (redix-api #228).
  final Permission recordedWith;
}

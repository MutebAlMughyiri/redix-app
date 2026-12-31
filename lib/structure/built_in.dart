// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// Which of the two items built into every project an item is, as the API names it (redix-api #226 D11); [none] for every other item.
enum BuiltIn {
  /// An item someone added.
  none,

  /// رأس المال, whose tables are the partners' capital.
  capital,

  /// توزيعات الأرباح, whose tables are what each partner took out.
  distributions,

  /// المبيعات, whose tables are what the units sold for, apart from the revenue (redix-api #229 D1).
  sales,
}

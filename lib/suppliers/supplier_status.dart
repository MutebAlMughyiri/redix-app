// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// Where a supplier stands, as the API names it.
enum SupplierStatus {
  /// In the register, for anyone to use.
  approved,

  /// Added from the field: it waits for the first expense on it to be approved.
  pendingApproval,
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// Where a permission request stands (redix-api #112).
enum PermissionRequestStatus {
  /// Asked, not decided.
  waiting,

  /// Applied as ticking is.
  approved,

  /// Refused, with its reason.
  rejected,
}

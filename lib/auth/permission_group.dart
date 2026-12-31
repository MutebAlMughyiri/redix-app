// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// The group of ticks a permission sits under, named as the API names it, in the order of the home tiles (redix-api #208 R15).
enum PermissionGroup {
  /// The admin's alone, never ticked in a project.
  everywhere,

  /// The project.
  project,

  /// Home.
  home,

  /// Entries.
  entries,

  /// Approvals.
  approvals,

  /// Accounts.
  accounts,

  /// Suppliers.
  suppliers,

  /// Contracts.
  contracts,

  /// Reports.
  reports,

  /// Project history.
  projectHistory,

  /// Users.
  users,

  /// Requests.
  requests,

  /// Structure.
  structure,

  /// Payment methods.
  paymentMethods,

  /// More info.
  moreInfo,

  /// Documents.
  documents,

  /// Project files.
  projectFiles;

  /// The key of the word heading the group.
  String get wordKey => 'permissions.group.$name';
}

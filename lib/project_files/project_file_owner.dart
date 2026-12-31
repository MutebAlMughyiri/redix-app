// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// Whose rule refused a part of a project file, as the API names it, each knowing the start of its words' keys: a refusal shows its owner's own word (redix-api #132 D14).
enum ProjectFileOwner {
  /// The file itself, read as a project: an account the project lacks, a file named in a row, a choice no list column holds, a report the project issued already.
  file('projects.loadFile'),

  /// Add entry, which every row goes through (AC-57.4).
  entry('expenses'),

  /// The structure: a category, an item or a table.
  structure('categories'),

  /// A column of the project, or a choice of a list column (redix-api #196).
  column('columns'),

  /// An account.
  account('accounts'),

  /// A contract.
  contract('contracts'),

  /// A supplier of the register.
  supplier('suppliers'),

  /// A payment method.
  paymentMethod('paymentMethods'),

  /// The reconciliation of the actual balances.
  reconciliation('reconciliations');

  const ProjectFileOwner(this.wordPrefix);

  /// The start of the keys of this owner's words.
  final String wordPrefix;
}

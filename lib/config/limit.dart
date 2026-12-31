// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// A limit the API's checks hold to, which `GET /config` answers under its [key] (redix-api #107 R8).
enum Limit {
  /// The longest description an entry keeps (BR-11).
  entryDescription('entryDescriptionMaxLength'),

  /// The longest name anything of a project may have: an account, an item, a table (naming.MaxLength).
  name('nameMaxLength'),

  /// The longest notes a transfer keeps (FR-23).
  transferNotes('transferNotesMaxLength'),

  /// The longest name a person may have (UC-007).
  personName('personNameMaxLength'),

  /// The longest mobile (UC-007).
  mobile('mobileMaxLength'),

  /// The longest email (redix-api #127).
  email('emailMaxLength'),

  /// The longest role name a person has in a project (the owner, 9 Nov 2026).
  roleName('roleNameMaxLength'),

  /// The longest reason a permission request or its refusal gives (redix-api #112 R8).
  permissionReason('permissionReasonMaxLength'),

  /// The longest description a project keeps (UC-004).
  projectDescription('projectDescriptionMaxLength'),

  /// The longest reason a project's rejection gives (AC-52.2).
  projectReason('projectReasonMaxLength'),

  /// The longest map link a project keeps as its location (redix-api #194).
  projectLocation('projectLocationMaxLength'),

  /// The longest reason an entry's rejection gives (AC-19.1).
  approvalReason('approvalReasonMaxLength'),

  /// The longest notes a contract keeps (UC-020).
  contractNotes('contractNotesMaxLength'),

  /// The most digits a supplier's VAT number has (BR-16).
  vatNumber('vatNumberMaxLength'),

  /// The longest name a document keeps (UC-064).
  documentName('documentNameMaxLength'),

  /// The longest group a document is kept in (UC-064).
  documentGroup('documentGroupMaxLength'),

  /// The longest value an entry gives a text column (FR-41).
  columnValue('columnValueMaxLength');

  const Limit(this.key);

  /// The key `GET /config` answers it under.
  final String key;
}

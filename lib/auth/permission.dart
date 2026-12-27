// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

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

/// What the API says a user may do, named as the API names it, one per action (redix-api #208 R3). The app grays a control from these, and a
/// project manager ticks them for each person in a project.
enum Permission {
  /// See the registered projects, and approve or reject them: the admin's, never ticked in a project.
  approveProjects(PermissionGroup.everywhere),

  /// Being in the project: its name, More info, the pickers Add entry reads, asking for permissions.
  readProject(PermissionGroup.project),

  /// The home summary's figures: surplus, completion, the balances' difference, totals by category.
  seeSummary(PermissionGroup.home),

  /// Others' entries in the entries list and Latest entries, of the tables one sees; one's own always show.
  seeOthersEntries(PermissionGroup.entries),

  /// Record and change one's own expense: a purchase or a payment.
  recordEntries(PermissionGroup.entries),

  /// Record and change one's own revenue entry.
  recordRevenue(PermissionGroup.entries),

  /// Record and change one's own capital paid in or distribution taken out (redix-api #226 D9).
  recordPartnersEquity(PermissionGroup.entries),

  /// Send a draft for approval.
  sendEntries(PermissionGroup.entries),

  /// Write a recorded entry's description.
  describeEntries(PermissionGroup.entries),

  /// An entry's invoice file.
  attachInvoices(PermissionGroup.entries),

  /// Change, send or delete another person's entry.
  manageAnyEntry(PermissionGroup.entries),

  /// Delete an entry not yet approved.
  deleteEntries(PermissionGroup.entries),

  /// Remove an approved entry.
  removeApprovedEntries(PermissionGroup.entries),

  /// Bring a removed entry back.
  restoreEntries(PermissionGroup.entries),

  /// The waiting list, and the waiting count on home.
  seeApprovals(PermissionGroup.approvals),

  /// Approve one entry or the selected ones.
  approveEntries(PermissionGroup.approvals),

  /// Reject a waiting entry with its reason.
  rejectEntries(PermissionGroup.approvals),

  /// Who approved or rejected what, and when.
  seeApprovalHistory(PermissionGroup.approvals),

  /// Accounts, their balances, the last balances check.
  seeAccounts(PermissionGroup.accounts),

  /// Every movement of one account.
  seeAccountHistory(PermissionGroup.accounts),

  /// A bank account or a cash custody.
  addAccounts(PermissionGroup.accounts),

  /// Name, custodian.
  editAccounts(PermissionGroup.accounts),

  /// Disable and enable accounts.
  disableAccounts(PermissionGroup.accounts),

  /// An account nothing used.
  deleteAccounts(PermissionGroup.accounts),

  /// Transfer between accounts.
  transferMoney(PermissionGroup.accounts),

  /// Record the actual balances (also needs every table).
  reconcileAccounts(PermissionGroup.accounts),

  /// Pay from any account, not only one's custody.
  chargeAnyAccount(PermissionGroup.accounts),

  /// The suppliers' register and their VAT numbers.
  seeSuppliers(PermissionGroup.suppliers),

  /// Add a supplier, waiting for approval unless one may approve.
  addSupplier(PermissionGroup.suppliers),

  /// Edit suppliers.
  editSuppliers(PermissionGroup.suppliers),

  /// Disable and enable suppliers.
  disableSuppliers(PermissionGroup.suppliers),

  /// A waiting supplier; one this person adds is approved at once.
  approveSuppliers(PermissionGroup.suppliers),

  /// Contracts, their values, what was paid and what remains.
  seeContracts(PermissionGroup.contracts),

  /// A contract, or a contract table in an item.
  addContracts(PermissionGroup.contracts),

  /// Edit contracts.
  editContracts(PermissionGroup.contracts),

  /// Disable and enable contracts.
  disableContracts(PermissionGroup.contracts),

  /// Delete a contract table holding no entry (findings row 668).
  deleteContracts(PermissionGroup.contracts),

  /// Attach contracts' documents.
  attachContractDocuments(PermissionGroup.contracts),

  /// The Expenses screen.
  seeExpenses(PermissionGroup.reports),

  /// The Revenue screen.
  seeRevenue(PermissionGroup.reports),

  /// The Capital and Profit distributions screens, and their lines on the summary (redix-api #226 D9).
  seePartnersEquity(PermissionGroup.reports),

  /// See items' reports.
  seeItemReports(PermissionGroup.reports),

  /// See contracts' reports.
  seeContractReports(PermissionGroup.reports),

  /// The Reports screen: the periodic reports, whichever tables one sees (findings row 498).
  seeReports(PermissionGroup.reports),

  /// Issue the next periodic report, whichever tables one sees (findings row 498).
  generateReports(PermissionGroup.reports),

  /// The Excel and PDF of every report.
  downloadReports(PermissionGroup.reports),

  /// The VAT screen.
  seeVat(PermissionGroup.reports),

  /// (also needs every table).
  downloadVatStatement(PermissionGroup.reports),

  /// Sees the project history.
  seeProjectHistory(PermissionGroup.projectHistory),

  /// The people, their permissions and tables; History's lines about people.
  seeUsers(PermissionGroup.users),

  /// Add users.
  addUsers(PermissionGroup.users),

  /// Name, email, mobile.
  editUsers(PermissionGroup.users),

  /// The project keeps one active holder.
  grantPermissions(PermissionGroup.users),

  /// Which tables each person sees; the holder sees every table.
  tickTables(PermissionGroup.users),

  /// Set role names.
  nameRoles(PermissionGroup.users),

  /// Disable and enable users.
  disableUsers(PermissionGroup.users),

  /// Take a person out of the project, unticking their «قراءة المشروع» (findings row 669).
  removeUsers(PermissionGroup.users),

  /// See permission requests.
  seePermissionRequests(PermissionGroup.requests),

  /// Notified of a new one.
  approvePermissionRequests(PermissionGroup.requests),

  /// Reject permission requests.
  rejectPermissionRequests(PermissionGroup.requests),

  /// See join requests.
  seeJoinRequests(PermissionGroup.requests),

  /// Notified of a new one.
  approveJoinRequests(PermissionGroup.requests),

  /// Reject join requests.
  rejectJoinRequests(PermissionGroup.requests),

  /// The Items and Columns screens.
  seeStructure(PermissionGroup.structure),

  /// Add categories.
  addCategories(PermissionGroup.structure),

  /// Name, order.
  editCategories(PermissionGroup.structure),

  /// Disable and enable categories.
  disableCategories(PermissionGroup.structure),

  /// Delete categories.
  deleteCategories(PermissionGroup.structure),

  /// Add items.
  addItems(PermissionGroup.structure),

  /// Name, side, category, percentages, the tables' order.
  editItems(PermissionGroup.structure),

  /// Disable and enable items.
  disableItems(PermissionGroup.structure),

  /// Delete an item holding no table.
  deleteItems(PermissionGroup.structure),

  /// Add tables.
  addTables(PermissionGroup.structure),

  /// The columns a table ticks.
  editTables(PermissionGroup.structure),

  /// Delete tables.
  deleteTables(PermissionGroup.structure),

  /// Add columns.
  addColumns(PermissionGroup.structure),

  /// Name, order, choices.
  editColumns(PermissionGroup.structure),

  /// And see where a column is used.
  deleteColumns(PermissionGroup.structure),

  /// See payment methods.
  seePaymentMethods(PermissionGroup.paymentMethods),

  /// Add payment methods.
  addPaymentMethods(PermissionGroup.paymentMethods),

  /// Name.
  editPaymentMethods(PermissionGroup.paymentMethods),

  /// Disable and enable payment methods.
  disablePaymentMethods(PermissionGroup.paymentMethods),

  /// Delete payment methods.
  deletePaymentMethods(PermissionGroup.paymentMethods),

  /// Name, description, location, time zone.
  editProject(PermissionGroup.moreInfo),

  /// Add units.
  addUnits(PermissionGroup.moreInfo),

  /// Name.
  editUnits(PermissionGroup.moreInfo),

  /// Delete units.
  deleteUnits(PermissionGroup.moreInfo),

  /// Close the project.
  closeProject(PermissionGroup.moreInfo),

  /// The project's documents, to open and download.
  seeDocuments(PermissionGroup.documents),

  /// Add documents.
  addDocuments(PermissionGroup.documents),

  /// Delete documents.
  deleteDocuments(PermissionGroup.documents),

  /// Export the project file.
  exportProjectFile(PermissionGroup.projectFiles),

  /// Load a project file.
  importProjectFile(PermissionGroup.projectFiles),

  /// Archive the project.
  archiveProject(PermissionGroup.projectFiles),

  /// Retrieve the project.
  retrieveProject(PermissionGroup.projectFiles);

  const Permission(this.group);

  /// The group of ticks it sits under.
  final PermissionGroup group;

  /// What can be ticked in a project, in this order: every permission but the system's own.
  static final List<Permission> inAProject = [for (final permission in values) if (permission.group != PermissionGroup.everywhere) permission];

  /// The permissions [names] name, leaving out a name this app does not know, so a permission the API adds later reads as nothing (redix-api #208 R14).
  static List<Permission> named(Iterable<Object?> names) => values.where((permission) => names.contains(permission.name)).toList();

  /// What taking it from someone asks: [removeUsers] for [readProject], which takes them out of the project (findings row 669), and
  /// [grantPermissions] for any other, as the API's users.TakeAsks says.
  Permission get takeAsks => this == readProject ? removeUsers : grantPermissions;

  /// The key of the word naming it.
  String get wordKey => 'permissions.$name';

  /// The key of the word explaining it.
  String get hintKey => 'permissions.${name}Hint';

  /// Why a control is gray for someone who does not hold it, «needs» and its name (redix-api #208 R7): the one sentence the app says, as the web does.
  String lackedIn(WordGetters words) => '${words.permissionsNeeds} «${words.text(wordKey)}»';
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:go_router/go_router.dart';
import 'package:redix/projects/project_settings_card.dart';
import 'package:redix/offline/local_store.dart';
import 'package:redix/attachments/invoice_capture.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/auth/biometrics.dart';
import 'package:redix/auth/email_code_screen.dart';
import 'package:redix/auth/session.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/main.dart';
import 'package:redix/projects/member_picker.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/structure/columns.dart';
import 'package:redix/ui/search_line.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/format/number_format.dart';
import 'package:redix/ui/arabic_spelling.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/words/app_language.dart';
import 'package:redix/ui/app_color.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:redix/config/local_config.dart';

import 'support/ui_checks.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

export 'support/ui_checks.dart';

/// The words the fake API serves: each key's value names its language and key, so a test reads which word is shown.
/// Today in Riyadh, the zone of the fake API's projects, [behind] the server's clock: the day an entry starts at, whatever the zone of the machine the
/// tests run on (redix-app #107). CI runs in UTC, three hours behind Riyadh.
DateTime riyadhToday({Duration behind = Duration.zero}) {
  final riyadh = DateTime.now().toUtc().subtract(behind).add(const Duration(hours: 3));
  return DateTime(riyadh.year, riyadh.month, riyadh.day);
}

Map<String, String> wordsIn(String language) => {
  for (final key in [
    'app.title', 'app.version',
    'legal.privacy', 'legal.terms', 'legal.licenses',
    'entries.share', 'entries.notFound', 'approvals.showAll', 'entryShare.item', 'entryShare.partner', 'entryShare.supplier', 'entryShare.contractor', 'entryShare.amount',
    'entryShare.date', 'entryShare.status', 'entryShare.account', 'entryShare.paymentMethod', 'entryShare.author', 'entryShare.description',
    'biometrics.hint', 'signIn.or', 'biometrics.failed', 'biometrics.useCode', 'biometrics.promptTitle', 'biometrics.promptCancel', 'biometrics.notAvailable', 'biometrics.notChanged',
    'projects.choose', 'projects.chooseHint', 'projects.defaultProject', 'projects.defaultSet', 'sharedSettings.defaultProject', 'sharedSettings.defaultProjectHint', 'sharedSettings.switchProject',
    'sharedSettings.appearance', 'sharedSettings.themeSystem', 'sharedSettings.themeLight', 'sharedSettings.themeDark', 'sharedSettings.entriesShown', 'sharedSettings.entriesShownHint',
    'signIn.emailOrMobile', 'signIn.sendCode', 'signIn.fingerprint', 'signIn.hint', 'signIn.codeTitle', 'signIn.codeSentForMobile', 'signIn.submit', 'signIn.anotherCode',
    'projects.timeZone', 'timeZone.riyadh', 'timeZone.beijing', 'timeZone.newYork',
    'expenses.accountNotForMethod', 'paymentMethods.paysFrom', 'paymentMethods.paysFromNothing', 'paymentMethods.unknownAccount',
    'auth.sendCode', 'auth.code', 'users.email', 'users.emailInvalid', 'users.emailRequired', 'users.emailTaken', 'users.mobileTaken', 'users.alreadyInProject', 'users.adminNotAdded', 'settings.myEmail', 'settings.myDetails',
    'signIn.invalidLogin', 'signIn.codeWrong', 'signIn.tooManyCodes', 'signIn.codesPaused', 'signIn.deviceBlocked', 'signIn.sessionExpired', 'signIn.noConnection', 'signIn.refused',
    'signIn.google', 'signIn.googleFailed',
    'myAccount.language', 'myAccount.arabic', 'myAccount.english', 'myAccount.languageNeedsNetwork',
    'permissions.title', 'permissions.hint', 'permissions.count', 'permissions.mine', 'permissions.mineHint', 'projects.loadFileWhat', 'projects.loadFile.rowsRefused',
    'projects.loadFile.notAProjectFile', 'projects.loadFile.newerVersion', 'projects.loadFile.projectFinished', 'projects.loadFile.attachmentNotInFile',
    'projects.archive', 'projects.retrieve', 'projects.retrieveNow', 'projects.retrieveAfter', 'projects.retrieveWhat', 'projects.retrieve.part.entries',
    'projects.retrieve.part.contracts', 'projects.retrieve.part.accounts', 'projects.retrieve.part.suppliers', 'projects.retrieve.part.partners', 'projects.retrieve.part.items',
    'projects.retrieve.part.attachments', 'projects.retrieve.notAnArchive', 'projects.retrieve.newerArchive',
    'projects.retrieve.archiveDoesNotFit', 'projects.retrieve.noConnection', 'projects.retrieve.refused', 'projects.retrieve.projectFinished', 'history.action.archived',
    'history.action.retrieved', 'permissions.manageProjectFiles', 'permissions.manageProjectFilesHint',
    'permissionRequests.ask', 'permissionRequests.title', 'permissionRequests.hint', 'permissionRequests.reason', 'permissionRequests.send',
    'permissionRequests.sent', 'permissionRequests.waiting', 'permissionRequests.approved', 'permissionRequests.withdraw', 'permissionRequests.withdrawn',
    'permissionRequests.listTitle', 'permissionRequests.empty', 'permissionRequests.loadFailed', 'permissionRequests.approve', 'permissionRequests.reject',
    'permissionRequests.rejectReason', 'permissionRequests.reasonRequired', 'permissionRequests.invalidReason', 'approvals.invalidReason', 'registered.reasonRequired', 'users.invalidRoleName', 'permissionRequests.nothingAsked', 'permissionRequests.lastManager', 'permissionRequests.noConnection',
    'permissionRequests.refused', 'notifications.permissionRequested', 'notifications.permissionRequestApproved',
    'notifications.permissionRequestRejected', 'history.thing.permissionRequest',
    'permissions.readProject', 'permissions.readProjectHint', 'permissions.manageUsers', 'permissions.manageUsersHint', 'permissions.seeAllCapital', 'permissions.seeChosenCapital', 'permissions.reportsGroup', 'permissions.managerSeesEveryTable', 'permissions.partnerSeesOwnTable', 'permissions.manageProject', 'permissions.manageProjectHint', 'permissions.manageStructure', 'permissions.manageStructureHint', 'permissions.manageSettings', 'permissions.manageSettingsHint', 'permissions.addSupplier', 'permissions.addSupplierHint', 'permissions.chargeAnyAccount', 'permissions.chargeAnyAccountHint', 'permissions.recordEntries', 'permissions.recordEntriesHint', 'permissions.manageAnyEntry', 'permissions.manageAnyEntryHint', 'permissions.deleteEntries', 'permissions.deleteEntriesHint', 'permissions.removeApprovedEntries', 'permissions.removeApprovedEntriesHint', 'permissions.attachFiles', 'permissions.attachFilesHint', 'permissions.approveEntries', 'permissions.approveEntriesHint', 'permissions.moveMoney', 'permissions.moveMoneyHint', 'permissions.seeReports', 'permissions.seeReportsHint', 'permissions.generateReports', 'permissions.generateReportsHint',
    'users.invalidPermission', 'users.lastManager', 'users.unknownPartner', 'users.otherProject',
    'projects.unitNameTaken',
    'projects.pending', 'projects.rejected', 'registered.title', 'registered.empty', 'registered.loadFailed', 'registered.approve', 'registered.reject',
    'registered.reason', 'registered.invalidReason', 'registered.notPending', 'registered.noConnection', 'registered.refused',
    'myAccount.signOut', 'myAccount.signOutQuestion', 'myAccount.signOutExplain',
    'sharedSettings.title', 'projects.new', 'projects.empty', 'projects.loadFailed', 'common.retry', 'projects.active',
    'projects.finished', 'projects.readOnly', 'projects.inactive', 'projects.startDate', 'projects.name', 'projects.units', 'projects.noUnits',
    'projects.unitName', 'projects.addUnit', 'projects.create', 'common.cancel', 'projects.close',
    'projects.closeQuestion', 'projects.closeExplain', 'projects.pendingEntries', 'projects.rename', 'projects.renameUnit', 'projects.save', 'projects.invalidName', 'projects.projectFinished', 'projects.noConnection',
    'projects.refused', 'projects.description', 'projects.invalidDescription', 'projectInfo.title', 'projectInfo.description',
    'projectInfo.descriptionHint', 'projectInfo.noDescription', 'projectInfo.save', 'projectInfo.saved',
    'users.title', 'users.noMatch', 'users.new', 'users.loadFailed', 'users.disabled', 'users.edit', 'users.disable',
    'users.enable', 'users.name', 'users.nameHint', 'users.mobile', 'users.add', 'users.save', 'users.disableQuestion', 'users.disableExplain', 'users.invalidName', 'users.invalidMobile',
    'users.noConnection', 'users.refused',
    'columns.title', 'columns.hint', 'columns.empty', 'columns.loadFailed', 'columns.noConnection', 'columns.refused', 'columns.projectFinished',
    'columns.invalidName', 'columns.invalidOrder', 'columns.new', 'columns.name', 'columns.typeText',
    'columns.typeNumber', 'columns.typeDate', 'columns.typeList', 'columns.typeFile', 'columns.choices', 'columns.required', 'columns.optional', 'columns.showInReports',
    'columns.inReports', 'columns.edit', 'columns.save',
   
    'categories.capitalItemExists', 'categories.categoryHasItems', 'categories.itemHasContract', 'categories.itemHasPartners', 'categories.itemOfOtherSide', 'categories.mainCategory',
    'categories.standsAlone', 'categories.typeCapital', 'columnSets.invalidName', 'columnSets.loadFailed', 'columnSets.name', 'columnSets.new', 'columnSets.noConnection',
    'columnSets.ofContracts', 'columnSets.ofTables', 'columnSets.open', 'columnSets.own', 'columnSets.projectFinished', 'columnSets.refused', 'columnSets.setInUse',
    'columnSets.setNameTaken', 'columnSets.title', 'columns.columnNameTaken', 'columns.fixed', 'columns.fixedColumn', 'columns.holds', 'columns.holdsEntry', 'columns.holdsLists',
    'columns.holdsTaken', 'columns.holdsValues', 'columns.invalidHolds', 'columns.removeAccount', 'columns.signedListExists', 'columns.typeAccount', 'columns.typeAgreement',
    'columns.typeDescription', 'columns.typeEntryAmount', 'columns.typeEntryDate', 'columns.typeMoney', 'columns.typePaymentMethod', 'columns.typeSupplier', 'expenses.invalidDate',
    'expenses.none', 'lists.choiceName', 'lists.choiceNameTaken', 'lists.invalidName', 'lists.invalidOrder', 'lists.listInUse', 'lists.listNameTaken', 'lists.loadFailed',
    'lists.minus', 'lists.name', 'lists.new', 'lists.newChoice', 'lists.noConnection', 'lists.none', 'lists.offer', 'lists.open', 'lists.plus', 'lists.projectFinished',
    'lists.refused', 'lists.stop', 'lists.stopped', 'lists.title', 'projects.exportTables', 'projects.importFile', 'projects.importNothing',
    'home.hideDetails', 'home.showDetails',
    'entries.title', 'entries.enteredAt', 'entries.mine', 'entries.showMore', 'entries.kind', 'entries.status', 'common.searchIn', 'common.search', 'common.filter', 'entries.empty', 'entries.new', 'entries.table', 'entries.tableSearchHint', 'entries.noTableMatch', 'entries.search', 'entries.searchHint', 'entries.purchases', 'entries.contractorPayments', 'entries.period', 'entries.clearFilters', 'entries.number', 'entries.numberAsk', 'entries.fileInvoice', 'entries.fileReceipt', 'entries.fileBankReceipt', 'entries.fileOther', 'entries.enteredBy', 'entries.loadFailed', 'entries.noConnection', 'entries.refused', 'entries.draft', 'entries.pendingApproval', 'entries.approved', 'entries.rejected', 'entries.reason', 'entries.fix', 'entries.edit', 'entries.send', 'entries.remove', 'entries.entryApproved', 'entries.entryWaitingForDecision', 'entries.notYourEntry', 'entries.reasonRequired', 'entries.entryIncomplete', 'entries.entryNotSubmittable', 'expenses.entryApproved', 'expenses.entryWaitingForDecision', 'expenses.notYourEntry', 'expenses.reasonRequired', 'reports.title', 'reports.periodic', 'reports.noneIssued', 'reports.issue', 'reports.issueQuestion', 'reports.issueExplain', 'reports.issued', 'reports.reportNumber', 'reports.pdf', 'reports.excel', 'reports.print', 'reports.share', 'reports.fileFailed', 'reports.needsGenerateReports', 'reports.previous', 'reports.current', 'reports.difference', 'reports.partners', 'reports.loadFailed', 'reports.noConnection', 'reports.refused', 'reports.itemTotal', 'reports.generalSubgroup', 'reports.contractValue', 'reports.openValue', 'reports.paid', 'reports.remaining', 'reports.overrun', 'reports.grandTotal', 'reports.pendingExpenses', 'reports.pendingRevenue', 'summary.pending', 'summary.pendingHint', 'summary.surplus', 'summary.surplusWithoutSales', 'summary.revenue', 'summary.expenses', 'summary.difference', 'summary.byCategory', 'summary.completion', 'summary.loadFailed', 'revenue.amount', 'revenue.loadFailed', 'vat.title', 'vat.quarter', 'vat.halfYear', 'vat.custom', 'vat.q1', 'vat.q2', 'vat.q3', 'vat.q4', 'vat.h1', 'vat.h2', 'vat.from', 'vat.to', 'accounts.reconcile', 'reconciliations.surplus', 'reconciliations.actualTotal', 'reconciliations.difference', 'reconciliations.differenceExplain', 'reconciliations.lastUpdated', 'reconciliations.never', 'reconciliations.enterTitle', 'reconciliations.books', 'reconciliations.save', 'reconciliations.loadFailed', 'reconciliations.noConnection', 'reconciliations.refused', 'reconciliations.unknownAccount', 'reconciliations.invalidAmount', 'reconciliations.nothingCounted', 'capital.total', 'capital.movements', 'capital.noMovements', 'capital.contribution', 'capital.withdrawal', 'capital.receiptAttached', 'capital.loadFailed', 'share.title', 'share.project', 'share.noProject', 'share.searchEntries', 'share.attach', 'share.newExpense', 'share.loadFailed', 'share.noConnection', 'share.refused', 'share.notYourEntry', 'share.entryNotAttachable', 'share.unknownAttachment', 'share.invoiceAlreadyAttached', 'notifications.title', 'notifications.empty', 'notifications.loadFailed', 'notifications.noConnection', 'notifications.refused', 'notifications.entrySubmitted', 'notifications.entryApproved', 'notifications.entryRejected', 'notifications.projectApproved', 'notifications.projectRejected', 'approvals.title', 'approvals.empty', 'approvals.loadFailed', 'approvals.noConnection', 'approvals.all', 'approvals.purchases', 'approvals.contractorPayments', 'approvals.approve', 'approvals.reject', 'approvals.approveSelected', 'approvals.enteredBy', 'approvals.openFile', 'approvals.fileFailed', 'approvals.rejectTitle', 'approvals.quickReason', 'approvals.reasonUnclear', 'approvals.reasonAmount', 'approvals.reasonItem', 'approvals.reasonDuplicate', 'approvals.reason', 'approvals.reasonHint', 'approvals.rejectSend', 'approvals.reasonRequired', 'approvals.entryNotPending', 'approvals.unknownEntry', 'approvals.refused',
    'expenses.keptOnPhone', 'offline.title', 'offline.empty', 'offline.autoSend', 'offline.sendNow', 'offline.withFile', 'offline.sendAgain',
    'categories.title', 'categories.hint', 'categories.empty', 'categories.loadFailed', 'categories.noConnection', 'categories.refused', 'categories.projectFinished',
    'categories.invalidName', 'categories.invalidOrder', 'categories.generalSubgroup', 'categories.subgroupInUse', 'categories.itemHasEntries', 'categories.itemTakesNoPurchases', 'categories.changeType', 'categories.tablePercentages', 'categories.tables', 'categories.tablesHint', 'categories.tablePurchases', 'categories.tableRevenue', 'categories.tableContract', 'categories.tableCapital', 'swipe.remove', 'swipe.question', 'swipe.removed', 'common.undo', 'entries.removeQuestion', 'entries.view', 'entries.notYours', 'documents.download', 'categories.side', 'categories.sideExpenses', 'categories.sideRevenue', 'categories.typeSale', 'categories.typeVatRefund', 'categories.typeOtherRevenue', 'categories.new', 'categories.categoryName', 'categories.items', 'categories.noItems',
    'categories.addItem', 'categories.itemName', 'categories.itemType', 'categories.typePurchases', 'categories.typeContractorPayments', 'categories.typeBoth', 'categories.rename',
    'categories.disable', 'categories.enable', 'categories.disabled', 'categories.save',
    'subgroups.new', 'categories.subgroupName',
   
    'history.thing.tableSight',
    'paymentMethods.title', 'paymentMethods.empty', 'paymentMethods.loadFailed', 'paymentMethods.noConnection', 'paymentMethods.refused', 'paymentMethods.projectFinished',
    'paymentMethods.invalidName', 'paymentMethods.new', 'paymentMethods.name', 'paymentMethods.rename', 'paymentMethods.save', 'paymentMethods.disable', 'paymentMethods.enable', 'paymentMethods.disabled', 'paymentMethods.paymentMethodUsed',
    'accounts.title', 'accounts.empty', 'accounts.loadFailed', 'accounts.noConnection', 'accounts.refused', 'accounts.projectFinished', 'accounts.invalidName', 'accounts.custodianRequired', 'accounts.unknownCustodian', 'accounts.new', 'accounts.edit', 'accounts.save', 'accounts.type', 'accounts.typeBank', 'accounts.typeCashCustody', 'accounts.name',
    'partners.title', 'partners.empty', 'partners.loadFailed', 'partners.noConnection', 'partners.refused', 'partners.projectFinished', 'partners.invalidName', 'partners.unknownUser', 'partners.userTaken', 'partners.itemNotOffered',
    'partners.new', 'partners.edit', 'partners.save', 'partners.name', 'partners.history', 'partners.delete', 'partners.deleteQuestion', 'partners.deleteKeepsMovements', 'partners.deleted', 'partners.partnerNotDeletable', 'partners.deleteRemovesMyDrafts', 'partners.myDraftsNeedDeleteEntries', 'partners.login', 'partners.noLogin', 'partners.loginHint',
    'suppliers.title', 'suppliers.empty', 'suppliers.loadFailed', 'suppliers.noConnection', 'suppliers.refused', 'suppliers.projectFinished', 'suppliers.invalidName', 'suppliers.invalidVatNumber',
    'suppliers.invalidMobile', 'suppliers.generalCashSupplier', 'suppliers.unknownItem', 'suppliers.new', 'suppliers.edit', 'suppliers.save', 'suppliers.name', 'suppliers.vatNumber',
    'suppliers.mobile', 'suppliers.defaultItem', 'suppliers.noDefaultItem', 'suppliers.pendingApproval', 'suppliers.disable', 'suppliers.enable', 'suppliers.disabled',
    'suppliers.pick', 'suppliers.searchHint', 'suppliers.noMatch', 'categories.noTableMatch', 'suppliers.quickAdd', 'suppliers.addAndPick', 'suppliers.pendingHint',
    'contracts.title', 'contracts.empty', 'contracts.loadFailed', 'contracts.noConnection', 'contracts.refused', 'contracts.projectFinished', 'contracts.unknownSupplier', 'contracts.itemNotOffered',
    'contracts.contractHasPayments', 'contracts.invalidValue', 'contracts.invalidUnitPrice', 'contracts.invalidQuantity', 'contracts.invalidNotes', 'contracts.new', 'contracts.edit', 'contracts.save',
    'contracts.contractor', 'contracts.item', 'contracts.openValue', 'contracts.contractValue', 'contracts.unitPrice', 'contracts.quantity', 'contracts.notes', 'contracts.value',
    'contracts.paid', 'contracts.remaining', 'contracts.open', 'contracts.overrun', 'contracts.notStarted', 'contracts.running', 'contracts.filterAll', 'contracts.filterOverrun',
    'contracts.filterOpenValue', 'contracts.disable', 'contracts.enable', 'contracts.disabled', 'contracts.documents', 'contracts.addDocument', 'contracts.unknownAttachment',
    'attachments.invalidFileType', 'attachments.imageTooLarge', 'attachments.projectFinished', 'attachments.noConnection', 'attachments.refused', 'attachments.cameraFailed', 'attachments.unreadable', 'attachments.fileEmpty',
    'attachments.retake', 'attachments.takePhoto', 'attachments.pickFile',
    'expenses.supplier', 'expenses.date',
    'expenses.total',
    'expenses.paymentMethod', 'expenses.account', 'expenses.noAccount', 'expenses.description',
    'expenses.send', 'expenses.saveDraft', 'expenses.sent', 'expenses.saved', 'expenses.noConnection', 'expenses.refused', 'expenses.projectFinished', 'expenses.unknownTable', 'expenses.invalidEntryId',
    'expenses.entryExists', 'expenses.unknownSupplier', 'expenses.unknownPaymentMethod', 'expenses.accountNotOffered', 'expenses.unknownAttachment',
    'expenses.invalidDescription', 'expenses.invalidAmount',
    'expenses.unknownColumn', 'expenses.invalidColumnValue', 'expenses.requiredColumnMissing', 'suppliers.mostUsed',
    'expenses.invoiceAlreadyAttached',
    'expenses.amount',     'contracts.pending', 'contracts.afterApproval', 'contractorPayments.remainingAfter',
    'contractorPayments.overrun', 'contractorPayments.savedOverrun', 'contractorPayments.inside', 'contractorPayments.outside', 'contractorPayments.outsideExplain',
    'documents.title', 'documents.none', 'documents.add', 'documents.name', 'documents.group', 'documents.groupHint', 'documents.file', 'documents.fileHint', 'documents.save', 'documents.saved', 'documents.loadFailed', 'documents.noConnection', 'documents.refused', 'documents.projectFinished', 'documents.invalidName', 'documents.invalidGroup', 'documents.fileRequired', 'documents.fileTooLarge',
                'capital.pendingEntries',     'reports.save', 'reports.downloaded',
    'reports.surplus',
    'expenses.loadFailed',
    'expenses.deductionNeedsDescription', 'accounts.custodian', 'accounts.noCustodian', 'accounts.disable', 'accounts.enable', 'accounts.disabled', 'accounts.myCustody', 'accounts.counted', 'accounts.history', 'accounts.delete', 'accounts.deleteQuestion', 'accounts.deleteCannotUndo', 'accounts.accountInUse', 'accounts.deleted', 'accounts.banks', 'accounts.custodies', 'transfers.title', 'transfers.button', 'transfers.from', 'transfers.to', 'transfers.balanceNow', 'transfers.amount', 'transfers.date', 'transfers.notes', 'transfers.save', 'transfers.sameAccount', 'transfers.invalidAmount', 'transfers.accountDisabled', 'transfers.insufficientBalance', 'transfers.unknownAccount', 'transfers.invalidNotes', 'transfers.noConnection', 'transfers.refused', 'transfers.projectFinished', 'approvals.accountShort', 'entryShare.accountShort', 'history.account', 'history.partner', 'history.all', 'history.partnerCreated', 'history.partnerChanged', 'history.partnerAccount', 'history.partnerDeleted', 'history.capitalIn', 'history.capitalOut', 'history.projectTitle', 'history.myTitle', 'history.person', 'history.kind', 'history.me', 'history.fromTo', 'permissions.seeProjectHistory', 'permissions.seeProjectHistoryHint', 'history.area.entries', 'history.area.accounts', 'history.area.partners', 'history.area.suppliers', 'history.area.structure', 'history.area.project', 'history.area.people', 'history.area.signIn', 'history.area.biometrics', 'history.area.details', 'history.action.created', 'history.action.changed', 'history.action.deleted', 'history.action.disabled', 'history.action.enabled', 'history.action.drafted', 'history.action.sent', 'history.action.approved', 'history.action.rejected', 'history.action.restored', 'history.action.registered', 'history.action.closed', 'history.action.attached', 'history.action.given', 'history.action.taken', 'history.action.issued', 'history.thing.entry', 'history.thing.invoice', 'history.thing.file', 'history.thing.account', 'history.thing.custody', 'history.thing.transfer', 'history.thing.reconciliation', 'history.thing.paymentMethod', 'history.thing.partner', 'history.thing.partnerLogin', 'history.thing.supplier', 'history.thing.contract', 'history.thing.contractDocument', 'history.thing.category', 'history.thing.item', 'history.thing.subgroup', 'history.thing.column', 'history.thing.project', 'history.thing.unit', 'history.thing.timeZone', 'history.thing.document', 'history.thing.periodicReport', 'history.thing.permission', 'history.thing.person', 'history.thing.roleName', 'history.thing.partnerSight', 'history.login.signIn', 'history.login.signOut', 'history.login.fingerprint', 'history.login.google', 'history.login.biometricsOn', 'history.login.biometricsOff', 'history.login.created', 'history.login.changed', 'history.empty', 'history.loadFailed', 'history.unknownAccount', 'history.accountCreated', 'history.accountChanged', 'history.nameWas', 'history.accountDisabled', 'history.accountEnabled', 'history.accountDeleted', 'history.custodianChanged', 'history.transfer', 'history.entryIn', 'history.entryOut', 'history.check', 'history.approvedBy', 'history.more', 'history.entryApproved', 'history.entryRejected', 'approvals.history', 'entries.kind',
  ])
    key: '$language $key',
  'partners.draftsBy': '$language partners.draftsBy {0}',
  'users.lastSeen': '$language users.lastSeen {0}',
  'users.neverSignedIn': '$language users.neverSignedIn',
  'entries.numberOf': '$language entries.numberOf {0}',
  'entries.countOf': '$language entries.countOf {0} {1}',
  'accounts.riyal': 'ر.س',
  'reports.itemsCount': '$language reports.itemsCount {0}',
  'reports.tablesCount': '$language reports.tablesCount {0}',
  'reports.entriesCount': '$language reports.entriesCount {0}',
  'share.attached': '$language share.attached {0}',
  'entries.numberFilterSet': '$language entries.numberFilterSet {0}',
  'settings.emailConfirm': '$language settings.emailConfirm {0}',
  'signIn.codeSent': '$language signIn.codeSent {0}',
  'signIn.anotherCodeIn': '$language signIn.anotherCodeIn {0}',
  'columnSets.counts': '$language columnSets.counts {0} {1}',
  'columns.removeFact': '$language columns.removeFact {0} {1}',
  'columns.removeValues': '$language columns.removeValues {0} {1} {2}',
  'lists.signedListExists': '$language lists.signedListExists {0}',
  'projects.importAdds': '$language projects.importAdds {0} {1}',
  'projects.importPart.accounts': '$language projects.importPart.accounts {0}',
  'projects.importPart.actualBalances': '$language projects.importPart.actualBalances {0}',
  'projects.importPart.categories': '$language projects.importPart.categories {0}',
  'projects.importPart.choices': '$language projects.importPart.choices {0}',
  'projects.importPart.columnSets': '$language projects.importPart.columnSets {0}',
  'projects.importPart.columns': '$language projects.importPart.columns {0}',
  'projects.importPart.items': '$language projects.importPart.items {0}',
  'projects.importPart.lists': '$language projects.importPart.lists {0}',
  'projects.importPart.paymentMethods': '$language projects.importPart.paymentMethods {0}',
  'projects.importPart.suppliers': '$language projects.importPart.suppliers {0}',
  'projects.importPart.tables': '$language projects.importPart.tables {0}',
  'projects.tablesFileName': '$language projects.tablesFileName {0}',
  'home.widgetReadAt': '$language home.widgetReadAt {0}',
  'projects.archiveFileName': '$language projects.archiveFileName {0} {1}',
  'projects.retrieveConfirm': '$language projects.retrieveConfirm {0} {1}',
  'permissionRequests.rejected': '$language permissionRequests.rejected {0}',
  'permissionRequests.gives': '$language permissionRequests.gives {0}',
  'permissionRequests.takes': '$language permissionRequests.takes {0}',
  'permissionRequests.rejectTitle': '$language permissionRequests.rejectTitle {0}',
  'permissionRequests.approvedDone': '$language permissionRequests.approvedDone {0}',
  'permissionRequests.rejectedDone': '$language permissionRequests.rejectedDone {0}',
  'projects.retrieveTakenBy': '$language projects.retrieveTakenBy {0}',
  'projects.retrieveDone': '$language projects.retrieveDone {0} {1}',
  'projects.retrieve.archiveOfAnotherProject': '$language projects.retrieve.archiveOfAnotherProject {0}',
  'projects.loadFileDone': '$language projects.loadFileDone {0} {1} {2}',
  'projects.loadFileDoneNoReport': '$language projects.loadFileDoneNoReport {0} {1}',
  'projects.loadFile.reportAlreadyIssued': '$language projects.loadFile.reportAlreadyIssued {0}',
  'projects.loadFile.accountNotInProject': '$language projects.loadFile.accountNotInProject {0}',
  'projects.loadFile.unknownChoice': '$language projects.loadFile.unknownChoice {0} {1}',
};

/// A kept session, as the secure storage holds it after a sign-in.
const keptSession = '{"accessToken": "kept-access", "refreshToken": "kept-refresh"}';

/// A kept session on a phone that uses a fingerprint or face.
const keptBiometricSession = '{"accessToken": "kept-access", "refreshToken": "kept-refresh", "usesBiometrics": true}';

/// What the admin holds everywhere.
const admin = ['approveProjects'];

/// What a project manager who also does the finance may do in a project.
const managerAndFinance = ['manageUsers', 'readProject', 'manageProject', 'manageStructure', 'manageSettings', 'addSupplier', 'recordEntries', 'deleteEntries', 'attachFiles', 'chargeAnyAccount', 'approveEntries', 'manageAnyEntry', 'moveMoney', 'seeReports', 'generateReports', 'manageProjectFiles'];

/// What someone in the field may do in a project.
const field = ['readProject', 'addSupplier', 'recordEntries', 'deleteEntries', 'attachFiles', 'seeReports'];

/// What someone who only reads a project may do in it.
const reader = ['readProject', 'seeReports'];

/// A picture of one pixel, which a test can draw.
const onePixelPng = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0, 0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

/// Report 1 as the API answers it once issued.
Map<String, Object> issuedReport() => {
  'number': 1,
  'issuedAt': '2026-11-05T20:00:00Z',
  'accounts': [
    {'name': 'البنك', 'type': 'bank', 'balance': 900},
  ],
  'accountsTotal': 900,
  'previousExpenses': 100,
  'expenses': 140,
  'expensesDifference': 40,
  'revenueCategories': [
    {'id': 'category-capital', 'name': 'رأس المال', 'total': 1000, 'entryCount': 0, 'items': <Map<String, Object>>[]},
  ],
  'revenue': 1000,
  'revenueWithoutSales': 1000,
  'categories': [
    {'id': 'category-1', 'name': 'التشطيب', 'total': 140, 'entryCount': 0, 'items': <Map<String, Object>>[]},
  ],
  'surplus': 860,
  'surplusWithoutSales': 860,
  'reconciliationDifference': 40,
  'pendingCount': 0,
  'pendingAmount': 0,
  'pendingRevenueCount': 0,
  'pendingRevenueAmount': 0,
  'capitalTotal': 1000,
  'partners': [
    {'name': 'A', 'balance': 1000, 'sharePercent': 100},
  ],
};

/// What waits for approval, as the API answers it: [expensesCount] expenses coming to [expensesAmount], and [revenueCount] revenue entries or partners' movements adding [revenueAmount].
Map<String, Object> waiting({int expensesCount = 0, double expensesAmount = 0, int revenueCount = 0, double revenueAmount = 0}) => {
  'expensesCount': expensesCount,
  'expensesAmount': expensesAmount,
  'revenueCount': revenueCount,
  'revenueAmount': revenueAmount,
};

/// The phone's camera and files, as the app's tests see them: each answers what the test chose, and nothing until it chooses.
class FakeCapture extends InvoiceCapture {
  final _sharedFiles = StreamController<PickedFile>.broadcast();

  /// Shares [file] to the app, as WhatsApp would.
  void share(PickedFile file) => _sharedFiles.add(file);

  /// The files the app sent to the printer, by name.
  final printed = <String>[];

  /// The files the app handed to the share sheet: their name and type.
  final sharedOut = <(String, String)>[];

  @override
  Future<void> printPdf(Uint8List bytes, String name) async => printed.add(name);

  @override
  Future<void> shareFile(Uint8List bytes, String name, String mimeType) async => sharedOut.add((name, mimeType));

  /// The texts the app handed to the share sheet.
  final sharedTexts = <String>[];

  @override
  Future<void> shareText(String text) async => sharedTexts.add(text);

  /// The files the app saved on the phone: their name and type.
  final savedOut = <(String, String)>[];

  @override
  Future<void> saveFile(Uint8List bytes, String name, String mimeType) async => savedOut.add((name, mimeType));

  @override
  Stream<PickedFile> shared() => _sharedFiles.stream;

  /// What the camera answers.
  var camera = PickedFile.none();

  /// What the files answer.
  var files = PickedFile.none();

  /// How many times the camera opened.
  var cameraOpened = 0;

  @override
  Future<PickedFile> fromCamera() async {
    cameraOpened++;
    return camera;
  }

  @override
  Future<PickedFile> fromFiles() async => files;

  @override
  Future<PickedFile> fromAnyFile() async => files;

  @override
  Future<PickedFile> fromProjectFiles() async => files;

  @override
  Future<PickedFile> fromArchives() async => files;
}

/// The phone's own fingerprint or face prompt, as the app's tests see it.
class FakePrompt extends Fake implements FlutterSecureStorage {
  /// What a read answers once the prompt passes: the fixed word, or nothing once a new fingerprint was added to the phone.
  String? answer = 'on';

  /// Whether the prompt fails, like a wrong finger, a locked sensor or a phone with no fingerprint.
  var fails = false;

  /// Whether the prompt never answers, like Cancel on Android.
  var neverAnswers = false;

  /// How many times the prompt has shown.
  var shown = 0;

  /// What the prompt was last told to show on Android.
  var options = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    shown++;
    options = aOptions?.toMap() ?? {};
    if (neverAnswers) {
      return Completer<String?>().future;
    }
    if (fails) {
      throw PlatformException(code: 'Exception encountered', message: 'Biometric authentication error');
    }
    return Future.value(answer);
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (fails) {
      throw PlatformException(code: 'Exception encountered', message: 'BIOMETRIC_UNAVAILABLE');
    }
  }
}

/// A phone's kept files, in memory.
class MemoryStore extends LocalStore {
  /// What is kept, by folder and name.
  final kept = <String, Map<String, Object>>{};

  @override
  Future<String> read(String folder, String name) async => kept[folder]?[name] as String? ?? '';

  @override
  Future<void> write(String folder, String name, String text) async => kept.putIfAbsent(folder, () => {})[name] = text;

  @override
  Future<Uint8List> readBytes(String folder, String name) async => kept[folder]?[name] as Uint8List? ?? Uint8List(0);

  @override
  Future<void> writeBytes(String folder, String name, List<int> bytes) async => kept.putIfAbsent(folder, () => {})[name] = Uint8List.fromList(bytes);

  @override
  Future<void> delete(String folder, String name) async => kept[folder]?.remove(name);

  @override
  Future<List<String>> namesIn(String folder) async => kept[folder]?.keys.toList() ?? [];

  @override
  Future<void> clear(String folder) async => kept.remove(folder);
}

/// The API as the app's tests see it: words for any language, and the answers of sign-in and refresh each test chooses.
/// The phone's browser, which keeps what it was asked to open.
class FakeBrowser extends UrlLauncherPlatform {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add('$url ${options.mode.name}');
    return true;
  }
}

class FakeApi {
  /// Whether the network is up; when false every request fails like a phone without signal.
  var online = true;

  /// The paths whose every request fails as the network does, like a read that takes longer than the app waits.
  final unreachable = <String>{};

  /// The status and problem code `POST /auth/email-code/finish` answers; 200 opens a session, and an empty code an empty body.
  var signInAnswer = (status: 200, code: '');

  /// The status and problem code `POST /auth/google/finish` answers; 200 opens a session (redix-api #188 R8).
  var googleFinishAnswer = (status: 200, code: '');

  /// What the app sent to `POST /auth/email-code/finish`: the login, the install and the code.
  final signIns = <Map<String, dynamic>>[];

  /// What the app sent to `POST /auth/google/finish`: the code, the verifier and the install.
  final googleFinishes = <Map<String, dynamic>>[];

  /// The status `POST /auth/refresh` answers; 200 renews the session.
  var refreshStatus = 200;

  /// How long an access token lasts, which every session answer says as `accessTokenExpiresAt` (redix-api #126). Zero leaves it out, so a case that is not about
  /// renewing on time leaves no renewal waiting when it ends, which flutter_test refuses.
  var accessTokenLifetime = Duration.zero;

  /// How far the API's clock runs behind the phone's, which its Date header says: a phone whose clock is fast still renews on time.
  var serverClockBehind = Duration.zero;

  /// What the signed-in user holds everywhere: every session says so.
  var permissions = <String>[];

  /// The project the signed-in user chose to land on, as every session says it; empty when none.
  var defaultProjectId = '';

  /// Whether this phone uses a fingerprint or face, as every session says it.
  var usesBiometrics = false;

  /// What turning a fingerprint or face on or off answers.
  var biometricsStatus = 200;

  /// What was last sent to turn a fingerprint or face on or off.
  final sentBiometrics = <bool>[];

  /// The projects the API holds, as it answers them.
  final projects = <Map<String, Object>>[];

  /// The status and problem code the API answers to a change of a project; 2xx makes the change. An empty code sends none.
  var projectAnswer = (status: 200, code: '');

  /// The projects waiting for the admin, as the API answers them.
  final registered = <Map<String, Object>>[];

  /// The status and problem code the API answers to a registration or a decision; 2xx makes it. An empty code sends none.
  var registrationAnswer = (status: 200, code: '');

  /// The registrations and decisions the app sent, as `path` and body.
  final sentRegistrations = <(String, Map<String, dynamic>)>[];

  /// The changes of a project the app sent, as `path` and body.
  final sentProjectChanges = <(String, Map<String, dynamic>)>[];

  /// The users the API holds, as it answers them.
  final users = <Map<String, Object>>[];

  /// The status and problem code the API answers to a change of a user; 2xx makes the change. An empty code sends none.
  var userAnswer = (status: 200, code: '');

  /// The changes of a user the app sent, as `path` and body.
  final sentUserChanges = <(String, Map<String, dynamic>)>[];

  /// Each project's categories, as the API answers them.
  final categories = <String, List<Map<String, Object>>>{};

  /// The status and problem code the API answers to a change of the structure; 2xx makes the change. An empty code sends none.
  var structureAnswer = (status: 200, code: '');

  /// What that answer says besides its code, such as the set a signed list is refused over.
  var structureAnswerExtra = const <String, Object>{};

  /// The changes of the structure the app sent, as `path` and body.
  final sentStructureChanges = <(String, Map<String, dynamic>)>[];

  /// The columns the API holds, by the address they are read at.
  final columns = <String, List<Map<String, Object>>>{};

  /// Each project's payment methods, as the API answers them.
  final paymentMethods = <String, List<Map<String, Object>>>{};

  /// Each project's accounts, as the API answers them.
  final accounts = <String, List<Map<String, Object>>>{};

  /// Each project's partners, as the API answers them.
  final partners = <String, List<Map<String, Object>>>{};

  /// Each project's supplier register, as the API answers it.
  final suppliers = <String, List<Map<String, Object>>>{};


  /// What the app asked the supplier search, in order.
  final supplierSearches = <String>[];

  /// While a search for one of these is asked, its answer waits for the completer.
  final heldSupplierSearches = <String, Completer<void>>{};

  /// Each project's contracts, as the API answers them.
  final contracts = <String, List<Map<String, Object>>>{};

  /// The files the app sent, as the bytes of each request read as text, which name each file.
  final sentAttachments = <String>[];

  /// Where each file was sent: an entry's file, or a document's.
  final sentAttachmentPaths = <String>[];

  /// The id the API gave each file it kept, in the order they were sent.
  final keptAttachmentIds = <String>[];

  /// The status and problem code the API answers to a file; 2xx keeps it. An empty code sends none.
  var attachmentAnswer = (status: 201, code: '');

  /// The entries the app sent, whatever their table, as their bodies (redix-api #110).
  final sentEntries = <Map<String, dynamic>>[];

  /// The status and answer the API gives an expense; 2xx records it.
  var entryAnswer = (status: 201, body: const <String, dynamic>{});

  /// The people of every project, as the API answers them.
  final members = <Map<String, String>>[];

  /// The status and problem code the API answers to a change of a project's settings; 2xx makes the change. An empty code sends none.
  var settingsAnswer = (status: 200, code: '');

  /// The changes of a project's settings the app sent, as `path` and body.
  final sentSettingsChanges = <(String, Map<String, dynamic>)>[];

  /// How many items and entries use each column, by its id, as its use answers (redix-api #193, R7); none of each otherwise.
  final columnUse = <String, ({int items, int entries})>{};

  /// Each project's column sets and lists, as the API answers them (redix-api #193).
  final columnSets = <String, List<Map<String, Object>>>{};
  final lists = <String, List<Map<String, Object>>>{};

  /// Adds a column set named [name] to the project [projectId], holding [columns] columns and used by [items] items, offered first to a new item of [forTables] and
  /// [forContracts].
  Map<String, Object> addColumnSet(String projectId, String name, {int columns = 2, int items = 0, List<String> forTables = const [], List<String> forContracts = const []}) {
    final set = <String, Object>{'id': 'set-${_nextStructureId++}', 'name': name, 'columns': columns, 'items': items, 'forTables': forTables, 'forContracts': forContracts};
    columnSets.putIfAbsent(projectId, () => []).add(set);
    return set;
  }

  /// Adds a list named [name] offering [choices] to the project [projectId].
  Map<String, Object> addList(String projectId, String name, {List<Map<String, Object>> choices = const []}) {
    final list = <String, Object>{'id': 'list-${_nextStructureId++}', 'name': name, 'choices': [...choices]};
    lists.putIfAbsent(projectId, () => []).add(list);
    return list;
  }

  /// Answers a project's column sets or its lists: the rows, or a change of one, or of a list's choices.
  http.Response _answerNamed(http.Request request, List<Map<String, Object>> rows) {
    if (request.method == 'GET') {
      return _json(rows, 200);
    }
    final segments = request.url.pathSegments;
    final body = _bodyOf(request);
    sentStructureChanges.add((_written(request), body));
    if (structureAnswer.status >= 300) {
      return _json({if (structureAnswer.code.isNotEmpty) 'code': structureAnswer.code, ...structureAnswerExtra}, structureAnswer.status);
    }
    final row = rows.where((row) => segments.length > 3 && row['id'] == segments[3]).firstOrNull ?? const <String, Object>{};
    final choices = row['choices'] as List<Map<String, Object>>? ?? [];
    switch (segments.sublist(2)) {
      case ['column-sets']:
        addColumnSet(segments[1], body['name'] as String);
      case ['lists']:
        addList(segments[1], body['name'] as String);
      case [_, _] when request.method == 'DELETE':
        rows.remove(row);
      case [_, _]:
        row['name'] = body['name'] as String;
      case [_, _, 'choices']:
        choices.add(choice('choice-${_nextStructureId++}', body['name'] as String, sign: body['sign'] as String));
      case [_, _, 'choices', 'reorder']:
        final order = body['ids'] as List<dynamic>;
        choices.sort((first, second) => order.indexOf(first['id']).compareTo(order.indexOf(second['id'])));
      case [_, _, 'choices', final id]:
        choices.singleWhere((choice) => choice['id'] == id).addAll(body.cast<String, Object>());
    }
    return _json({}, 200);
  }

  var _nextStructureId = 0;

  /// How many times the app renewed its session.
  var refreshes = 0;

  /// How many times the app told the API it signed out.
  var signOuts = 0;

  /// The signed-in user's email, as every session says it (redix-api #127); a confirmed new address replaces it.
  var email = 'owner@example.com';

  /// The signed-in user's name and mobile, as every session says them; what «اسمي وجوالي» keeps replaces them (redix-api #190 D12).
  var displayName = 'A Z';
  var mobile = '';

  /// The status and problem code `PUT /me` answers; below 300 it keeps what was sent.
  var detailsAnswer = (status: 204, code: '');

  /// What the app sent to `PUT /me`.
  final sentDetails = <Map<String, dynamic>>[];

  /// The status and problem code `POST /auth/email-code`, `POST /me/email` and `POST /me/email/confirm` answer, by path; a path not named
  /// answers as the API does when it takes the request (redix-api #127). An empty code sends none.
  final codeAnswers = <String, ({int status, String code})>{};

  /// The requests about a code by email the app sent, as path, body and the language it asked in (redix-api #127).
  final sentCodeRequests = <(String, Map<String, dynamic>, String)>[];

  /// Refresh tokens already replaced. One sent again answers 401, as the real API answers it.
  final _replacedRefreshTokens = <String>{};

  /// How many sessions the API has issued, so that each gets a refresh token of its own.
  var _issued = 0;

  /// The entries the project holds, newest first.
  final entryRows = <Map<String, Object>>[];

  /// How many of the newest each read of the entries list asked for, 0 for every one (redix-app #105).
  final entryReads = <int>[];

  /// What each read of the entries list asked for besides how many: the search and the filters (redix-app #104).
  final entryQueries = <Map<String, List<String>>>[];

  /// The entries read one at a time, as an opened entry reads itself (findings row 201).
  final entryRowReads = <String>[];

  /// Whether the entry [row] holds to the search [address] asks, as the API's EntrySearch decides.
  static bool _searchKeeps(Map<String, Object> row, Uri address) {
    final query = address.queryParametersAll;
    String one(String name) => query[name]?.single ?? '';
    final kinds = query['kinds'] ?? const [];
    final statuses = query['statuses'] ?? const [];
    final standing = row['status'] as String;
    final date = row['entryDate'] as String;
    return (one('mine') != 'true' || row['isMine'] == true) &&
        (kinds.isEmpty || kinds.contains(row['kind'])) &&
        (statuses.isEmpty || statuses.contains(standing)) &&
        (one('from').isEmpty || date.compareTo(one('from')) >= 0) &&
        (one('to').isEmpty || date.compareTo(one('to')) <= 0) &&
        (one('number').isEmpty || '${row['number']}' == one('number')) &&
        (one('attachable') != 'true' || row['takesAFile'] == true) &&
        _holds(address, row['amount']! as num, [row['itemName'], row['partnerName'], row['supplierName'], row['authorName']]);
  }

  /// Whether what [address] says was typed is in one of [words] or in [amount], as the API's ArabicSpelling.Holds decides (redix-app #104).
  static bool _holds(Uri address, num amount, List<Object?> words) =>
      sameSpelling([...words, if (amount != 0) searchableAmount(amount.toDouble())].join(' ')).contains(sameSpelling(address.queryParameters['text'] ?? ''));

  /// What each entry holds, read to change it.
  final entryDetails = <String, Object>{};

  /// What was asked of an entry: its id, the action and the body.
  final sentEntryChanges = <(String, String, Map<String, dynamic>)>[];

  /// What a change to an entry answers.
  var entryChangeAnswer = (status: 200, code: '');

  /// While set, a change to an entry waits for this before it answers.
  Completer<void> heldEntryChange = Completer<void>()..complete();

  /// While set, the project's list of entries waits for this before it answers.
  Completer<void> heldEntries = Completer<void>()..complete();

  /// While set, the project's summary waits for this before it answers.
  Completer<void> heldSummary = Completer<void>()..complete();

  /// The addresses entries were sent to, in order: `entries`, or `entries/{id}` for a change.
  final sentEntryPaths = <String>[];

  /// Adds an entry to the project, named [id] or else by its place, and numbered [number] or else by its place, as the API numbers what it keeps (redix-api #128).
  Map<String, Object> addEntry({
    String id = '',
    int number = 0,
    String kind = 'purchase',
    bool takesAFile = true,
    String status = 'pendingApproval',
    String rejectionReason = '',
    double amount = 1150,
    bool isMine = true,
    String itemName = 'بند اللياسة',
    String partnerName = '',
    String description = '',
    String accountName = 'حساب المؤسسة',
    String paymentMethodName = '',
    double accountShortBy = 0,
  }) {
    final row = <String, Object>{
      'id': id.isEmpty ? 'entry-${entryRows.length}' : id,
      'number': number == 0 ? entryRows.length + 1 : number,
      'kind': kind,
      'status': status,
      'rejectionReason': rejectionReason,
      'entryDate': '2026-11-05',
      'enteredAt': '2026-11-06T11:05:00Z',
      'amount': amount,
      'itemName': itemName,
      'supplierName': kind == 'purchase' || kind == 'contractorPayment' ? 'شركة A' : '',
      'authorName': 'B',
      'isMine': isMine,
      'partnerName': partnerName,
      'description': description,
      'accountName': accountName,
      'paymentMethodName': paymentMethodName,
      'accountShortBy': accountShortBy,
      'takesAFile': takesAFile,
    };
    entryRows.insert(0, row);
    return row;
  }

  /// What waits for a decision.
  final pendingEntries = <Map<String, Object>>[];

  /// The entries the app asked to approve, by request.
  final sentApprovals = <List<String>>[];

  /// What the API refuses to approve, by entry, with the code.
  final approvalFailures = <String, String>{};

  /// The rejections the app sent.
  final sentRejections = <(String, String)>[];

  /// Adds an entry waiting for a decision.
  Map<String, Object> addPending({
    int number = 1,
    String kind = 'purchase',
    double amount = 1150,
    String description = '',
    String attachmentId = 'attachment-1',
    String contentType = 'image/png',
    String fileName = 'invoice-2617.png',
    String partnerName = '',
    double accountBalance = 5000,
    double accountWaiting = 1150,
    double accountShortBy = 0,
  }) {
    final entry = <String, Object>{
      'id': 'entry-${pendingEntries.length}',
      'number': number,
      'kind': kind,
      'entryDate': '2026-11-05',
      'amount': amount,
      'itemName': 'بند اللياسة',
      'supplierName': 'شركة A',
      'accountName': 'حساب المؤسسة',
      'description': description,
      'attachmentId': attachmentId,
      'contentType': contentType,
      'fileName': fileName,
      'authorName': 'B',
      'partnerName': partnerName,
      'accountBalance': accountBalance,
      'accountWaiting': accountWaiting,
      'accountShortBy': accountShortBy,
    };
    pendingEntries.add(entry);
    return entry;
  }

  /// What the summary answers.
  var summaryAnswer = <String, Object>{
    'revenue': 0,
    'expenses': 0,
    'surplus': 0,
    'wasReconciled': false,
    'reconciliationDifference': 0,
    'waiting': waiting(),
    'completionPercent': 0,
    'categories': <Map<String, Object>>[],
    'revenueCategories': <Map<String, Object>>[],
  };

  /// What an item's report answers.
  /// The addresses item reports were read at: an item's, or one contract's (the owner, 12 Nov 2026).
  final itemReportReads = <String>[];

  var itemReportAnswer = <String, Object>{'itemName': 'البلاط', 'categoryName': 'التشطيب', 'total': 0, 'subgroups': <Map<String, Object>>[], 'contracts': <Map<String, Object>>[]};

  /// The project's documents, as the API holds them.
  final documentRows = <Map<String, Object>>[];

  /// The document changes sent: the path and the form fields sent, with the file's name as `file`.
  final sentDocuments = <(String, Map<String, String>)>[];

  /// The periodic reports issued, newest first.
  final periodicRows = <Map<String, Object>>[];

  /// What a periodic report answers.
  var periodicAnswer = <String, Object>{};

  /// The files the app asked for, by address.
  final sentFileReads = <String>[];

  /// What the app sent to reconcile the accounts, by path.
  final sentMoney = <(String, Map<String, dynamic>)>[];

  /// The project files the app sent to load (UC-071): the path and the file's name.
  final sentProjectFiles = <(String, String)>[];

  /// What the API answers a project file's load: once loaded, how many entries in how many tables and the report, and the project then holds entries (D4, D15).
  var projectFileAnswer = (
    status: 200,
    body: <String, Object>{
      'adds': [
        {'part': 'items', 'count': 4},
        {'part': 'columnSets', 'count': 2},
      ],
      'entries': 8,
      'tables': 6,
      'report': 7,
    },
  );

  /// Every request someone sent to change their permissions (redix-api #112): what it asks and why.
  final sentPermissionRequests = <Map<String, dynamic>>[];

  /// Every decision on a request and every withdrawal: its address, and what it carried.
  final permissionDecisions = <(String, Map<String, dynamic>)>[];

  /// The person's latest request, as …/permission-requests/mine answers it: none, or one.
  var myPermissionRequest = <Map<String, Object>>[];

  /// The requests waiting in the project, as the managers' list answers them.
  final waitingPermissionRequests = <Map<String, Object>>[];

  /// What asking, withdrawing and deciding answer.
  var permissionRequestAnswer = (status: 200, body: <String, Object>{});

  /// A request as the API sends it.
  static Map<String, Object> permissionRequestRow({String id = 'request-0', String displayName = 'سارة', List<String> gives = const ['moveMoney'], List<String> takes = const ['seeReports'], String reason = 'أنقل المال', String status = 'waiting', String rejectionReason = ''}) =>
      {'id': id, 'userId': 'user-9', 'displayName': displayName, 'gives': gives, 'takes': takes, 'reason': reason, 'askedAt': '2026-11-18T10:00:00Z', 'status': status, 'rejectionReason': rejectionReason};

  /// Every archive sent to a retrieve (UC-073): its address with its query, and its file's name.
  final sentArchives = <(String, String)>[];

  /// What a retrieve and its preview answer.
  var retrieveAnswer = (
    status: 200,
    body: <String, Object>{
      'archivedAt': '2026-11-11T18:15:04Z',
      'archivedBy': 'A',
      'now': {'entries': 1056, 'contracts': 37, 'accounts': 4, 'suppliers': 35, 'partners': 7, 'items': 34, 'attachments': 6},
      'after': {'entries': 1000, 'contracts': 35, 'accounts': 4, 'suppliers': 33, 'partners': 7, 'items': 34, 'attachments': 4},
    },
  );

  /// What the API answers a reconciliation.
  var moneyAnswer = (status: 200, code: '');

  /// What the accounts hold against the books.
  var reconciliationAnswer = <String, Object>{'at': '0001-01-01T00:00:00', 'surplus': 0, 'actualTotal': 0, 'difference': 0, 'balances': <Map<String, Object>>[]};

  /// The total capital.
  var capitalTotal = 0.0;

  /// Each partner's capital.
  final capitalLines = <Map<String, Object>>[];

  /// Each partner's movements, newest first.
  final movementRows = <Map<String, Object>>[];

  /// Adds a line to the capital.
  void addCapitalLine(String id, double balance, double sharePercent) {
    capitalLines.add({'id': id, 'name': id, 'isMine': false, 'balance': balance, 'sharePercent': sharePercent});
  }

  /// Adds a movement, named after the choice of «نوع الحركة» it took (redix-api #129).
  void addMovement({String movementName = 'إضافة مبلغ', double amount = 100, String attachmentId = '', String cashReason = ''}) {
    movementRows.add({
      'id': 'movement-${movementRows.length}',
      'movementName': movementName,
      'date': '2026-11-05',
      'amount': amount,
      'description': 'زاد رصيده',
      'cashReason': cashReason,
      'accountName': 'حساب المؤسسة',
      'attachmentId': attachmentId,
      'contentType': attachmentId.isEmpty ? '' : 'image/png',
      'fileName': attachmentId.isEmpty ? '' : 'receipt.png',
    });
  }

  /// The invoices the app attached: to which entry, and what it sent.
  final sentInvoices = <(String, Map<String, dynamic>)>[];

  /// What the API answers an invoice attached.
  var invoiceAnswer = (status: 200, code: '');

  /// What the user was told, newest first.
  final notificationRows = <Map<String, Object>>[];

  /// Adds something the user was told.
  void addNotification({String kind = 'entrySubmitted', String entryId = 'entry-0', bool isRead = false}) {
    notificationRows.insert(0, {
      'id': 'notification-${notificationRows.length}',
      'kind': kind,
      'projectId': 'project-0',
      'projectName': 'مشروع A',
      'entryId': entryId,
      'at': '2026-11-05T10:00:00Z',
      'isRead': isRead,
    });
  }

  /// How many times the phone asked what changed.
  var syncs = 0;

  /// What the lists of a project hold now.
  var syncStamp = 'stamp-1';

  /// The lists a sync answers, by address.
  var syncLists = const <String, Object>{};

  /// Who signing in makes the user.
  var userId = 'user-signed-in';

  /// What a change waits on before it is answered, to hold one on its way.
  var holdWrites = Future<void>.value();

  /// The paths the app read, in order.
  final sentReads = <String>[];

  /// Access tokens the API treats as expired, answering 401 with no body.
  final expiredAccessTokens = <String>{};

  /// The access tokens the app sent, in order.
  final sentAccessTokens = <String>[];

  /// The client the app's requests reach.
  late final client = MockClient((request) async {
    final path = request.url.path;
    if (!online || unreachable.contains(path)) {
      throw http.ClientException('offline');
    }
    if (request.method == 'GET') {
      sentReads.add(path);
    } else if (!path.startsWith('/auth')) {
      await holdWrites;
    }
    if (path == '/time-zones') {
      return _json(timeZones, 200);
    }
    if (path.startsWith('/translations/')) {
      return http.Response.bytes(utf8.encode(jsonEncode(wordsIn(request.url.pathSegments.last))), 200, headers: {'etag': '"1"'});
    }
    final accessToken = (request.headers['Authorization'] ?? '').replaceFirst('Bearer ', '');
    if (path.startsWith('/projects') || path.startsWith('/users')) {
      sentAccessTokens.add(accessToken);
      if (expiredAccessTokens.contains(accessToken)) {
        return http.Response('', 401);
      }
    }
    if (path == '/notifications') {
      return _json(notificationRows, 200);
    }
    if (path.startsWith('/notifications/')) {
      notificationRows.singleWhere((row) => row['id'] == request.url.pathSegments[1])['isRead'] = true;
      return _json(const <String, Object>{}, 200);
    }
    if (path == '/auth/sign-out') {
      signOuts++;
      return http.Response('', 204);
    }
    if (path == '/auth/email-code' || path.startsWith('/me/email')) {
      return _answerCode(request);
    }
    if (path == '/me') {
      return _keepDetails(request);
    }
    if (path == '/me/history') {
      return _answerMyHistory(request);
    }
    if (path.endsWith('/sync')) {
      syncs++;
      final since = request.url.queryParameters['since'] ?? '';
      return _json({'stamp': syncStamp, 'lists': since == syncStamp ? const <String, Object>{} : syncLists}, 200);
    }
    if (path.startsWith('/projects')) {
      return _answerProjects(request);
    }
    if (path.startsWith('/users')) {
      return _answerUsers(request);
    }
    if (path == '/auth/email-code/finish') {
      signIns.add(_bodyOf(request));
      usesBiometrics = false;
    }
    if (path == '/auth/google/finish') {
      googleFinishes.add(jsonDecode(request.body) as Map<String, dynamic>);
    }
    if (path == '/auth/refresh') {
      refreshes++;
      final refreshToken = (jsonDecode(request.body) as Map<String, dynamic>)['refreshToken'] as String;
      if (_replacedRefreshTokens.contains(refreshToken)) {
        return http.Response('{"code": "sessionExpired"}', 401);
      }
      if (refreshStatus == 200) {
        _replacedRefreshTokens.add(refreshToken);
      }
    }
    if (path == '/auth/biometrics') {
      final on = (jsonDecode(request.body) as Map<String, dynamic>)['on'] as bool;
      sentBiometrics.add(on);
      usesBiometrics = biometricsStatus == 200 ? on : usesBiometrics;
    }
    final (status, code) = switch (path) {
      '/auth/email-code/finish' => (signInAnswer.status, signInAnswer.code),
      '/auth/google/finish' => (googleFinishAnswer.status, googleFinishAnswer.code),
      '/auth/biometrics' => (biometricsStatus, 'refused'),
      _ => (refreshStatus, 'sessionExpired'),
    };
    final expiresAt = accessTokenLifetime == Duration.zero ? '' : ', "accessTokenExpiresAt": "${serverNow.add(accessTokenLifetime).toIso8601String()}"';
    final body = status == 200
        ? '{"accessToken": "new-access", "refreshToken": "new-refresh-${_issued++}"$expiresAt, "permissions": ${jsonEncode(permissions)}, "defaultProjectId": "$defaultProjectId", "usesBiometrics": $usesBiometrics, "userId": "$userId", "displayName": "$displayName", "email": "$email", "mobile": "$mobile"}'
        : code.isEmpty
        ? ''
        : '{"code": "$code"}';
    return http.Response.bytes(utf8.encode(body), status, headers: {'date': HttpDate.format(serverNow)});
  });

  /// Adds a project to what the API holds, with [units] named in order.
  /// [row] as the API answers it in [projectId]: with the code a change of it by the signed-in user would be refused with now, as the API's changeRefusal decides it
  /// (redix-api findings row 398).
  Map<String, Object> _answeredRow(Map<String, Object> row, String projectId) {
    final project = projects.firstWhere((project) => project['id'] == projectId);
    final held = (project['permissions']! as List<dynamic>).cast<String>();
    final manages = held.contains('manageAnyEntry');
    final status = row['status'];
    final recordedWith = const ['purchase', 'contractorPayment'].contains(row['kind']) ? 'recordEntries' : 'moveMoney';
    final refusal = project['status'] == 'finished'
        ? 'projectFinished'
        : status == 'approved'
        ? 'entryApproved'
        : row['isMine'] != true && (status == 'draft' || !manages)
        ? 'notYourEntry'
        : status == 'pendingApproval' && !manages
        ? 'entryWaitingForDecision'
        : held.contains(recordedWith)
        ? ''
        : 'unknownTable';
    return {...row, 'changeRefusal': refusal};
  }

  Map<String, Object> addProject(
    String name, {
    String status = 'active',
    String startDate = '2026-03-01',
    List<String> units = const [],
    String rejectionReason = '',
    String description = '',
    String roleName = '',
    List<String> permissions = managerAndFinance,
  }) {
    final id = 'project-${projects.length}';
    final project = <String, Object>{
      'id': id,
      'name': name,
      'startDate': startDate,
      'status': status,
      'rejectionReason': rejectionReason,
      'description': description,
      'roleName': roleName,
      'isInactive': false,
      'units': [for (final (index, unit) in units.indexed) {'id': '$id-unit-$index', 'name': unit}],
      'timeZone': 'Asia/Riyadh',
      'utcOffsetMinutes': 180,
      'permissions': permissions,
      'unseenTables': <String>[],
    };
    projects.add(project);
    return project;
  }

  /// Makes the signed-in user inactive in [project], as [addProject] answered it, as its manager's «تعطيل» does: the list says so, and holds none of his permissions there
  /// (redix-api #126).
  void makeInactive(Map<String, Object> project) => project
    ..['isInactive'] = true
    ..['permissions'] = <String>[];

  /// Adds a payment method to the project [projectId], as the API holds it: paying from [accountIds], or from every account the project has when none are
  /// named (redix-app #109, R4).
  Map<String, Object> addPaymentMethod(String projectId, String name, {bool isActive = true, List<String> accountIds = const []}) {
    final paysFrom = accountIds.isNotEmpty ? [...accountIds] : [for (final account in accounts[projectId] ?? const <Map<String, Object>>[]) account['id']! as String];
    final method = <String, Object>{'id': 'method-${_nextStructureId++}', 'name': name, 'isActive': isActive, 'accountIds': paysFrom};
    paymentMethods.putIfAbsent(projectId, () => []).add(method);
    return method;
  }

  http.Response _answerPaymentMethods(http.Request request) {
    final segments = request.url.pathSegments;
    final list = paymentMethods.putIfAbsent(segments[1], () => []);
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    final body = _bodyOf(request);
    sentSettingsChanges.add((_written(request), body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    switch (segments.sublist(3)) {
      case []:
        addPaymentMethod(segments[1], body['name'] as String, accountIds: [for (final id in body['accountIds'] as List<dynamic>? ?? const []) id as String]);
      case [final id] when request.method == 'DELETE':
        list.removeWhere((row) => row['id'] == id);
      case [final id, 'disable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = false;
      case [final id, 'enable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = true;
      case [final id]:
        final method = list.singleWhere((row) => row['id'] == id);
        method['name'] = body['name'] as String;
        if (body['accountIds'] case final List<dynamic> accountIds) {
          method['accountIds'] = [for (final accountId in accountIds) accountId as String];
        }
    }
    return _json({}, 200);
  }

  /// Adds someone to the people every project can choose among.
  void addMember(String id, String displayName) => members.add({'id': id, 'displayName': displayName});

  /// Adds an account to the project [projectId], as the API holds it, holding [balance]: what its entries and transfers moved (redix-app #89).
  Map<String, Object> addAccount(
    String projectId,
    String name, {
    String type = 'bank',
    double balance = 0,
    String custodianId = '',
    String custodianName = '',
    bool isMine = false,
    bool isActive = true,
    bool isUsed = false,
  }) {
    final account = <String, Object>{
      'id': 'account-${_nextStructureId++}',
      'type': type,
      'name': name,
      'balance': balance,
      'custodianId': custodianId,
      'custodianName': custodianName,
      'isMine': isMine,
      'isActive': isActive,
      'isUsed': isUsed,
    };
    accounts.putIfAbsent(projectId, () => []).add(account);
    for (final method in paymentMethods[projectId] ?? const <Map<String, Object>>[]) {
      (method['accountIds']! as List<String>).add(account['id']! as String);
    }
    return account;
  }

  String _memberName(String id) => members.where((member) => member['id'] == id).map((member) => member['displayName']!).join();

  http.Response _answerAccounts(http.Request request) {
    final segments = request.url.pathSegments;
    final list = accounts.putIfAbsent(segments[1], () => []);
    if (segments.last == 'offered') {
      final chargesAny = (projects.singleWhere((project) => project['id'] == segments[1])['permissions']! as List<String>).contains('chargeAnyAccount');
      return _json(list.where((row) => (row['isActive']! as bool) && (chargesAny || (row['isMine']! as bool))).toList(), 200);
    }
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    final body = _bodyOf(request);
    sentSettingsChanges.add((_written(request), body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    final custodianId = body['custodianId'] as String? ?? '';
    switch (segments.sublist(3)) {
      case []:
        addAccount(segments[1], body['name'] as String, type: body['type'] as String, custodianId: custodianId, custodianName: _memberName(custodianId));
      case [final id, 'disable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = false;
      case [final id, 'enable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = true;
      case [final id] when request.method == 'DELETE':
        list.removeWhere((row) => row['id'] == id);
      case [final id]:
        list.singleWhere((row) => row['id'] == id)
          ..['name'] = body['name'] as String
          ..['custodianId'] = custodianId
          ..['custodianName'] = _memberName(custodianId);
    }
    return _json({}, 200);
  }

  /// The transfers the app sent: the project and what it sent.
  final sentTransfers = <(String, Map<String, dynamic>)>[];

  /// Moves a sent transfer's amount between its two accounts at once, as the API does (FR-23), unless [settingsAnswer] refuses it.
  http.Response _answerTransfer(http.Request request) {
    final projectId = request.url.pathSegments[1];
    final body = _bodyOf(request);
    sentTransfers.add((projectId, body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    final list = accounts[projectId]!;
    final amount = (body['amount'] as num).toDouble();
    final from = list.singleWhere((row) => row['id'] == body['fromAccountId']);
    final to = list.singleWhere((row) => row['id'] == body['toAccountId']);
    from['balance'] = (from['balance']! as double) - amount;
    to['balance'] = (to['balance']! as double) + amount;
    from['isUsed'] = true;
    to['isUsed'] = true;
    return _json({}, 200);
  }

  /// The account history of each project, newest first, as the API answers it (redix-app #89).
  final accountHistory = <String, List<Map<String, Object>>>{};

  /// The history addresses the app read, with their filters and page.
  final historyReads = <Uri>[];

  /// Adds a line of [kind] to the history of [projectId], newest first, naming the account [accountId] for the account filter.
  Map<String, Object> addHistoryLine(String projectId, String kind, {String accountId = '', String by = 'A', String account = 'حساب المؤسسة', String otherAccount = '', double amount = 0, String entryKind = 'purchase', String nameWas = '', String custodian = ''}) {
    final list = accountHistory.putIfAbsent(projectId, () => []);
    final line = <String, Object>{
      'id': 1000 - list.length,
      'at': '2026-11-10T11:05:00Z',
      'by': by,
      'kind': kind,
      'account': account,
      'otherAccount': otherAccount,
      'amount': amount,
      'entryKind': entryKind,
      'nameWas': nameWas,
      'custodian': custodian,
      'accountId': accountId,
    };
    list.add(line);
    return line;
  }

  http.Response _answerAccountHistory(http.Request request) {
    historyReads.add(request.url);
    final query = request.url.queryParameters;
    final before = int.parse(query['before'] ?? '0');
    final lines = (accountHistory[request.url.pathSegments[1]] ?? const <Map<String, Object>>[])
        .where((line) => before == 0 || (line['id']! as int) < before)
        .where((line) => (query['account'] ?? '').isEmpty || line['accountId'] == query['account'])
        .where((line) => _holds(request.url, line['amount']! as num, [line['by'], line['account'], line['otherAccount'], line['nameWas'], line['custodian']]))
        .take(50)
        .toList();
    return _json(lines, 200);
  }

  /// The partner history of each project, newest first, as the API answers it (redix-app #101).
  final partnerHistory = <String, List<Map<String, Object>>>{};

  /// Adds a line of [kind] to the partner history of [projectId], newest first, naming [partnerId] for the partner filter.
  Map<String, Object> addPartnerHistoryLine(String projectId, String kind, {String partnerId = '', String by = 'A', String partner = 'خالد', String account = '', double amount = 0, String nameWas = '', String login = ''}) {
    final list = partnerHistory.putIfAbsent(projectId, () => []);
    final line = <String, Object>{'id': 2000 - list.length, 'at': '2026-11-10T11:05:00Z', 'by': by, 'kind': kind, 'partner': partner, 'account': account, 'amount': amount, 'nameWas': nameWas, 'login': login, 'partnerId': partnerId};
    list.add(line);
    return line;
  }

  http.Response _answerPartnerHistory(http.Request request) {
    historyReads.add(request.url);
    final query = request.url.queryParameters;
    final lines = (partnerHistory[request.url.pathSegments[1]] ?? const <Map<String, Object>>[])
        .where((line) => (query['partner'] ?? '').isEmpty || line['partnerId'] == query['partner'])
        .where((line) => _holds(request.url, line['amount']! as num, [line['by'], line['partner'], line['account'], line['nameWas'], line['login']]))
        .take(50)
        .toList();
    return _json(lines, 200);
  }

  /// «سجل المشروع» of each project, newest first, as the API answers it (redix-api #86).
  final projectHistory = <String, List<Map<String, Object>>>{};

  /// Adds a line saying [action] was done to [thing] called [name] to the history of [projectId], newest first, under [area], by the person [byId] called [by].
  Map<String, Object> addProjectHistoryLine(String projectId, String action, String thing, {String name = '', String area = 'entries', String by = 'A', String byId = '', String about = '', String nameWas = '', String from = '', String to = '', double amount = 0}) {
    final list = projectHistory.putIfAbsent(projectId, () => []);
    final line = <String, Object>{'id': 4000 - list.length, 'at': '2026-11-18T07:42:00Z', 'by': by, 'byId': byId, 'area': area, 'action': action, 'thing': thing, 'name': name, 'about': about, 'nameWas': nameWas, 'from': from, 'to': to, 'amount': amount};
    list.add(line);
    return line;
  }

  http.Response _answerProjectHistory(http.Request request) {
    historyReads.add(request.url);
    final query = request.url.queryParameters;
    final lines = (projectHistory[request.url.pathSegments[1]] ?? const <Map<String, Object>>[])
        .where((line) => (query['area'] ?? '').isEmpty || line['area'] == query['area'])
        .where((line) => (query['by'] ?? '').isEmpty || line['byId'] == query['by'])
        .where((line) => _holds(request.url, line['amount']! as num, [line['by'], line['name'], line['about'], line['nameWas'], line['from'], line['to']]))
        .take(50)
        .toList();
    return _json(lines, 200);
  }

  /// «سجلي», newest first, as the API answers it (redix-api #86).
  final myHistory = <Map<String, Object>>[];

  /// Adds a line saying [kind] happened to the signed-in login, newest first, under [area], by [by].
  Map<String, Object> addMyHistoryLine(String kind, {String area = 'signIn', String by = 'A', String about = ''}) {
    final line = <String, Object>{'id': 5000 - myHistory.length, 'at': '2026-11-18T07:58:00Z', 'by': by, 'area': area, 'kind': kind, 'about': about};
    myHistory.add(line);
    return line;
  }

  http.Response _answerMyHistory(http.Request request) {
    historyReads.add(request.url);
    final query = request.url.queryParameters;
    final lines = myHistory.where((line) => (query['area'] ?? '').isEmpty || line['area'] == query['area']).where((line) => _holds(request.url, 0, [line['by'], line['about']])).toList();
    return _json(lines, 200);
  }

  /// The approval history of each project, newest first, as the API answers it (the owner, 12 Nov 2026).
  final approvalHistory = <String, List<Map<String, Object>>>{};

  /// Adds a decision of [kind], approved or rejected, to the approval history of [projectId], newest first, on an entry of [entryKind] for the kind filter.
  Map<String, Object> addApprovalHistoryLine(String projectId, String kind, {String entryKind = 'purchase', String by = 'A', String item = 'البلاط', String party = 'شركة النخيل', double amount = 1150, String reason = ''}) {
    final list = approvalHistory.putIfAbsent(projectId, () => []);
    final line = <String, Object>{'id': 3000 - list.length, 'at': '2026-11-12T09:30:00Z', 'by': by, 'kind': kind, 'item': item, 'party': party, 'amount': amount, 'reason': reason, 'entryKind': entryKind};
    list.add(line);
    return line;
  }

  http.Response _answerApprovalHistory(http.Request request) {
    historyReads.add(request.url);
    final query = request.url.queryParameters;
    final lines = (approvalHistory[request.url.pathSegments[1]] ?? const <Map<String, Object>>[])
        .where((line) => (query['kind'] ?? '').isEmpty || line['entryKind'] == query['kind'])
        .where((line) => _holds(request.url, line['amount']! as num, [line['by'], line['item'], line['party'], line['reason']]))
        .take(50)
        .toList();
    return _json(lines, 200);
  }

  /// Adds a partner to the project [projectId], as the API holds them: a table of the capital item [itemId] (redix-api #109), whose own account is [userId], called [userName]. Who sees
  /// them is chosen on people's permissions (redix-api #106).
  Map<String, Object> addPartner(
    String projectId,
    String name, {
    String userId = '',
    String userName = '',
    String itemId = 'item-capital',
    bool mayDelete = true,
    List<String> othersDrafts = const [],
    List<Map<String, Object>> myDrafts = const [],
  }) {
    final partner = <String, Object>{
      'id': 'partner-${_nextStructureId++}',
      'name': name,
      'userId': userId,
      'userName': userName,
      'itemId': itemId,
      'mayDelete': mayDelete,
      'othersDrafts': othersDrafts,
      'myDrafts': myDrafts,
    };
    partners.putIfAbsent(projectId, () => []).add(partner);
    return partner;
  }

  http.Response _answerPartners(http.Request request) {
    final segments = request.url.pathSegments;
    final list = partners.putIfAbsent(segments[1], () => []);
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    final body = _bodyOf(request);
    sentSettingsChanges.add((_written(request), body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    final userId = body['userId'] as String? ?? '';
    if (request.method == 'DELETE') {
      list.removeWhere((row) => row['id'] == segments[3]);
    } else if (segments.length == 3) {
      addPartner(segments[1], body['name'] as String, userId: userId, userName: _memberName(userId));
    } else {
      list.singleWhere((row) => row['id'] == segments[3])
        ..['name'] = body['name'] as String
        ..['userId'] = userId
        ..['userName'] = _memberName(userId);
    }
    return _json({}, 200);
  }

  /// Adds a supplier to the project [projectId], as the API holds it.
  Map<String, Object> addSupplier(
    String projectId,
    String name, {
    String vatNumber = '',
    String mobile = '',
    String defaultItemId = '',
    String defaultItemName = '',
    String status = 'approved',
    bool isActive = true,
    int timesUsed = 0,
  }) {
    final supplier = <String, Object>{
      'id': 'supplier-${_nextStructureId++}',
      'name': name,
      'vatNumber': vatNumber,
      'mobile': mobile,
      'defaultItemId': defaultItemId,
      'defaultItemName': defaultItemName,
      'status': status,
      'isActive': isActive,
      'timesUsed': timesUsed,
    };
    suppliers.putIfAbsent(projectId, () => []).add(supplier);
    return supplier;
  }

  http.Response _answerSuppliers(http.Request request) {
    final segments = request.url.pathSegments;
    final list = suppliers.putIfAbsent(segments[1], () => []);
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    return _changeSuppliers(request, list);
  }

  Future<http.Response> _searchSuppliers(http.Request request) async {
    final text = request.url.queryParameters['text']!;
    supplierSearches.add(text);
    await heldSupplierSearches[text]?.future;
    bool matches(Map<String, Object> row) => (row['isActive']! as bool) && (text.length < 3 || (row['name']! as String).contains(text) || (row['vatNumber']! as String).contains(text));
    return _json(suppliers.putIfAbsent(request.url.pathSegments[1], () => []).where(matches).toList(), 200);
  }

  http.Response _changeSuppliers(http.Request request, List<Map<String, Object>> list) {
    final segments = request.url.pathSegments;
    final body = _bodyOf(request);
    sentSettingsChanges.add((_written(request), body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    final vatNumber = body['vatNumber'] as String? ?? '';
    final mobile = body['mobile'] as String? ?? '';
    final defaultItemId = body['defaultItemId'] as String? ?? '';
    final itemName = [for (final category in categories[segments[1]] ?? const <Map<String, Object>>[]) ...category['items']! as List<Map<String, Object>>].where((item) => item['id'] == defaultItemId).map((item) => item['name']! as String).join();
    switch (segments.sublist(3)) {
      case []:
        final keepsSettings = (projects.singleWhere((project) => project['id'] == segments[1])['permissions']! as List<String>).contains('manageSettings');
        return _json(addSupplier(segments[1], body['name'] as String, vatNumber: vatNumber, mobile: mobile, defaultItemId: defaultItemId, defaultItemName: itemName, status: keepsSettings ? 'approved' : 'pendingApproval'), 201);
      case [final id, 'disable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = false;
      case [final id, 'enable']:
        list.singleWhere((row) => row['id'] == id)['isActive'] = true;
      case [final id]:
        list.singleWhere((row) => row['id'] == id)
          ..['name'] = body['name'] as String
          ..['vatNumber'] = vatNumber
          ..['mobile'] = mobile
          ..['defaultItemId'] = defaultItemId
          ..['defaultItemName'] = itemName;
    }
    return _json({}, 200);
  }

  /// Adds a contract to the project [projectId], as the API holds it: its remaining reckoned as the API reckons it.
  Map<String, Object> addContract(
    String projectId,
    String supplierName, {
    String itemName = 'البلاط',
    double value = 0,
    bool isOpenValue = false,
    double unitPrice = 0,
    double quantity = 0,
    String notes = '',
    double paid = 0,
    double pending = 0,
    bool isActive = true,
    String itemId = 'item-of-contract',
    String supplierId = 'supplier-of-contract',
    bool hasPayments = false,
  }) {
    final contract = <String, Object>{
      'id': 'contract-${_nextStructureId++}',
      'itemId': itemId,
      'supplierId': supplierId,
      'hasPayments': hasPayments,
      'supplierName': supplierName,
      'pending': pending,
      'itemName': itemName,
      'value': value,
      'isOpenValue': isOpenValue,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'notes': notes,
      'paid': paid,
      'isActive': isActive,
      'documents': <Map<String, String>>[],
    };
    _figure(contract);
    contracts.putIfAbsent(projectId, () => []).add(contract);
    return contract;
  }

  /// Works out what the API answers of [contract] from its value, what was paid and waits, and whether it is active: what remains, now and
  /// once approved, whether it is overrun, and the word of how it stands (findings row 297).
  void _figure(Map<String, Object> contract) {
    final value = contract['value']! as double;
    final isOpenValue = contract['isOpenValue']! as bool;
    final paid = contract['paid']! as double;
    final pending = contract['pending']! as double;
    final isOverrun = !isOpenValue && paid > value;
    final standing = switch ((contract['isActive']! as bool, isOverrun, isOpenValue, paid)) {
      (false, _, _, _) => 'disabled',
      (_, true, _, _) => 'overrun',
      (_, _, true, _) => 'openValue',
      (_, _, _, 0) => 'notStarted',
      _ => 'running',
    };
    contract
      ..['remaining'] = isOpenValue ? 0.0 : value - paid
      ..['remainingAfterApproval'] = isOpenValue ? 0.0 : value - paid - pending
      ..['isOverrun'] = isOverrun
      ..['standingWordKey'] = 'contracts.$standing';
  }

  http.Response _answerContracts(http.Request request) {
    final segments = request.url.pathSegments;
    final list = contracts.putIfAbsent(segments[1], () => []);
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    final body = _bodyOf(request);
    sentSettingsChanges.add((_written(request), body));
    if (settingsAnswer.status >= 300) {
      return _json({if (settingsAnswer.code.isNotEmpty) 'code': settingsAnswer.code}, settingsAnswer.status);
    }
    switch (segments.sublist(3)) {
      case []:
        addContract(
          segments[1],
          suppliers[segments[1]]!.singleWhere((row) => row['id'] == body['supplierId'])['name']! as String,
          value: body['value'] as double,
          isOpenValue: body['isOpenValue'] as bool,
          unitPrice: body['unitPrice'] as double,
          quantity: body['quantity'] as double,
          notes: body['notes'] as String,
        );
      case [final id, 'disable']:
        _figure(list.singleWhere((row) => row['id'] == id)..['isActive'] = false);
      case [final id, 'enable']:
        _figure(list.singleWhere((row) => row['id'] == id)..['isActive'] = true);
      case [final id]:
        _figure(list.singleWhere((row) => row['id'] == id)
          ..['value'] = body['value'] as double
          ..['isOpenValue'] = body['isOpenValue'] as bool
          ..['unitPrice'] = body['unitPrice'] as double
          ..['quantity'] = body['quantity'] as double
          ..['notes'] = body['notes'] as String);
    }
    return _json({}, 200);
  }

  /// The categories of [list] an entry of [kind] may choose from, as the API's OfferedOf answers them: the active ones, each with its active items of
  /// that type or of both, and none left with no item.
  List<Map<String, Object>> _offeredOf(List<Map<String, Object>> list, String kind) => [
        for (final category in list.where((category) => category['isActive']! as bool))
          if ([for (final item in category['items']! as List<Map<String, Object>>) if ((item['isActive']! as bool) && (item['type'] == 'both' || item['type'] == kind)) item] case final items when items.isNotEmpty)
            {...category, 'items': items},
      ];

  /// The item types whose entries are revenue.
  static const revenueTypes = {'sale', 'vatRefund', 'otherRevenue', 'capital'};

  /// Adds a category to the project [projectId], as the API holds it, of expenses until a revenue item goes into it.
  Map<String, Object> addCategory(String projectId, String name, {bool isActive = true, bool isRevenue = false}) {
    final category = <String, Object>{'id': 'category-${_nextStructureId++}', 'name': name, 'isRevenue': isRevenue, 'isActive': isActive, 'standsAlone': false, 'items': <Map<String, Object>>[]};
    categories.putIfAbsent(projectId, () => []).add(category);
    return category;
  }

  /// Adds an item standing alone to the project [projectId], as the API lists it (redix-api #193, R19).
  Map<String, Object> addStandingItem(String projectId, String name, {String type = 'both'}) {
    final line = addCategory(projectId, name)..['standsAlone'] = true;
    final item = addItem(line, name, type: type);
    line['id'] = item['id']!;
    return item;
  }

  /// Adds an item to [category], as the API holds it, with its general group and any [subgroups], pointing at [setId] and [contractsSetId], or at sets of its own.
  Map<String, Object> addItem(
    Map<String, Object> category,
    String name, {
    String type = 'both',
    bool isActive = true,
    List<String> subgroups = const [],
    String setId = '',
    String contractsSetId = '',
  }) {
    final id = 'item-${_nextStructureId++}';
    final item = <String, Object>{
      'id': id,
      'name': name,
      'type': type,
      'isActive': isActive,
      'showsTablePercentages': false,
      if (type != 'contractorPayments') 'setId': setId.isEmpty ? setOf(id) : setId,
      if (type == 'both' || type == 'contractorPayments') 'contractsSetId': contractsSetId.isEmpty ? contractsSetOf(id) : contractsSetId,
      'subgroups': <Map<String, Object>>[
        for (final subgroup in ['', ...subgroups]) {'id': 'subgroup-${_nextStructureId++}', 'name': subgroup},
      ],
    };
    (category['items']! as List<Map<String, Object>>).add(item);
    category['isRevenue'] = category['isRevenue'] == true || revenueTypes.contains(type);
    return item;
  }

  /// The column set of the tables of the item [itemId], and that of its contracts, unless it was given another.
  static String setOf(String itemId) => 'set-of-$itemId';
  static String contractsSetOf(String itemId) => 'contracts-set-of-$itemId';

  /// The address of the columns of the tables of the item [itemId], and of its contracts'.
  static String columnsPathOf(String projectId, String itemId) => Columns.pathOf(projectId, setOf(itemId));
  static String contractColumnsPathOf(String projectId, String itemId) => Columns.pathOf(projectId, contractsSetOf(itemId));

  /// The contract tables an item lists beside its subgroups, by item.
  final contractTables = <String, List<Map<String, Object>>>{};

  /// The order of an item's tables once one was sent, by item.
  final tableOrders = <String, List<String>>{};

  /// The tables of the item [itemId] as the API lists them: its general table named after it, each subgroup, then its contract tables, in the order last sent.
  List<Map<String, Object>> tablesOf(String itemId) {
    final item = [for (final list in categories.values) for (final category in list) ...category['items']! as List<Map<String, Object>>].singleWhere((row) => row['id'] == itemId);
    final tables = <Map<String, Object>>[
      for (final subgroup in item['subgroups']! as List<Map<String, Object>>)
        {'id': subgroup['id']!, 'kind': (subgroup['name']! as String).isEmpty ? 'general' : 'subgroup', 'name': (subgroup['name']! as String).isEmpty ? item['name']! : subgroup['name']!, 'count': 0},
      ...contractTables[itemId] ?? const <Map<String, Object>>[],
    ];
    final order = tableOrders[itemId] ?? const <String>[];
    return order.isEmpty ? tables : [for (final id in order) ...tables.where((table) => table['id'] == id)];
  }

  /// Every table an entry may go into, as `GET /entry-tables` answers (redix-app #84, redix-api #101): by active category, each active item that takes purchases with its general
  /// and named tables, and each that takes contractor payments with its active contracts. A contract on an item the test never added to a category is listed under one category of
  /// its own. Whoever moves money in the project also gets the revenue items, and last a group with no id and no name holding each active partner.
  List<Map<String, Object>> entryTablesOf(String projectId, {bool everyPartner = false}) {
    final movesMoney = everyPartner || (projects.singleWhere((project) => project['id'] == projectId)['permissions']! as List<String>).contains('moveMoney');
    final active = (contracts[projectId] ?? const <Map<String, Object>>[]).where((contract) => contract['isActive']! as bool).toList();
    List<String> keysOf(String setId) => [for (final column in columnsAt(Columns.pathOf(projectId, setId))) column['key']! as String];
    List<Map<String, Object>> contractTablesOf(String itemId, String setId) => [
      for (final contract in active.where((contract) => contract['itemId'] == itemId))
        {'id': contract['id']!, 'kind': 'contract', 'name': contract['supplierName']!, 'setId': setId, 'columnKeys': keysOf(setId)},
    ];
    Map<String, Object> itemOf(Map<String, Object> item) {
      final type = item['type']! as String;
      final isRevenue = const ['sale', 'vatRefund', 'otherRevenue'].contains(type);
      return {
        'id': item['id']!,
        'name': item['name']!,
        'isRevenue': isRevenue,
        'tables': [
          if (type == 'purchases' || type == 'both' || isRevenue && movesMoney)
            for (final subgroup in item['subgroups']! as List<Map<String, Object>>)
              {
                'id': subgroup['id']!,
                'kind': (subgroup['name']! as String).isEmpty ? 'general' : 'subgroup',
                'name': (subgroup['name']! as String).isEmpty ? item['name']! : subgroup['name']!,
                'setId': item['setId']!,
                'columnKeys': keysOf(item['setId']! as String),
              },
          if (type == 'contractorPayments' || type == 'both') ...contractTablesOf(item['id']! as String, item['contractsSetId']! as String),
        ],
      };
    }

    final listed = categories[projectId] ?? const <Map<String, Object>>[];
    final itemIds = {for (final category in listed) for (final item in category['items']! as List<Map<String, Object>>) item['id']};
    final elsewhere = {for (final contract in active.where((contract) => !itemIds.contains(contract['itemId']))) contract['itemId']! as String: contract['itemName']!};
    return [
      for (final category in listed.where((category) => category['isActive']! as bool))
        {
          'id': category['id']!,
          'name': category['name']!,
          'standsAlone': category['standsAlone']!,
          'items': [
            for (final item in (category['items']! as List<Map<String, Object>>).where((item) => item['isActive']! as bool).map(itemOf))
              if ((item['tables']! as List<Object>).isNotEmpty) item,
          ],
        },
      if (elsewhere.isNotEmpty)
        {
          'id': 'category-of-contracts',
          'name': 'العقود',
          'standsAlone': false,
          'items': [
            for (final MapEntry(key: itemId, value: name) in elsewhere.entries) {'id': itemId, 'name': name, 'isRevenue': false, 'tables': contractTablesOf(itemId, contractsSetOf(itemId))},
          ],
        },
      if (movesMoney)
        {
          'id': 'category-capital',
          'name': 'رأس المال',
          'standsAlone': false,
          'items': [
            for (final itemId in {for (final partner in partners[projectId] ?? const <Map<String, Object>>[]) partner['itemId']! as String})
              {
                'id': itemId,
                'name': 'رأس المال',
                'isRevenue': true,
                'tables': [
                  for (final partner in (partners[projectId] ?? const <Map<String, Object>>[]).where((partner) => partner['itemId'] == itemId))
                    {'id': partner['id']!, 'kind': 'partner', 'name': partner['name']!, 'setId': setOf(itemId), 'columnKeys': keysOf(setOf(itemId))},
                ],
              },
          ],
        },
    ].where((category) => (category['items']! as List<Object>).isNotEmpty).toList();
  }

  http.Response _answerStructure(http.Request request) {
    final segments = request.url.pathSegments;
    final list = categories.putIfAbsent(segments[1], () => []);
    if (request.method == 'GET' && segments.length == 5 && segments[4] == 'tables') {
      return _json(tablesOf(segments[3]), 200);
    }
    if (request.method == 'GET' && segments.last == 'offered') {
      return _json(_offeredOf(list, request.url.queryParameters['itemType']!), 200);
    }
    if (request.method == 'GET') {
      return _json(list, 200);
    }
    final body = _bodyOf(request);
    sentStructureChanges.add((_written(request), body));
    if (structureAnswer.status >= 300) {
      return _json({if (structureAnswer.code.isNotEmpty) 'code': structureAnswer.code}, structureAnswer.status);
    }
    final items = [for (final category in list) ...category['items']! as List<Map<String, Object>>];
    final rows = segments[2] == 'categories' ? list : items;
    final row = segments.length > 3 ? rows.where((row) => row['id'] == segments[3]).firstOrNull ?? const <String, Object>{} : const <String, Object>{};
    void reorderBy(List<Map<String, Object>> rows) {
      final order = body['ids'] as List<dynamic>;
      rows.sort((first, second) => order.indexOf(first['id']).compareTo(order.indexOf(second['id'])));
    }

    switch (segments.sublist(2)) {
      case ['categories']:
        addCategory(segments[1], body['name'] as String, isRevenue: body['isRevenue'] as bool);
      case ['categories', 'reorder']:
        reorderBy(list);
      case ['categories', _] when request.method == 'DELETE':
        list.remove(row);
      case ['items']:
        if (body['categoryId'] case final String categoryId) {
          addItem(list.singleWhere((category) => category['id'] == categoryId), body['name'] as String, type: body['type'] as String);
        } else {
          addStandingItem(segments[1], body['name'] as String, type: body['type'] as String);
        }
      case ['items', _, 'category']:
        for (final category in list) {
          (category['items']! as List<Map<String, Object>>).remove(row);
        }
        list.removeWhere((category) => category['standsAlone'] == true && (category['items']! as List<Object>).isEmpty);
        if (body['categoryId'] case final String categoryId) {
          (list.singleWhere((category) => category['id'] == categoryId)['items']! as List<Map<String, Object>>).add(row);
        } else {
          list.add({...row, 'isRevenue': revenueTypes.contains(row['type']), 'standsAlone': true, 'items': [row]});
        }
      case ['items', _, 'column-sets']:
        row.addAll(body.cast<String, Object>());
      case ['items', _, 'own-columns']:
        final setId = addColumnSet(segments[1], row['name']! as String)['id']!;
        row[body['ofContracts'] as bool ? 'contractsSetId' : 'setId'] = setId;
      case ['categories', _, 'items', 'reorder']:
        reorderBy(row['items']! as List<Map<String, Object>>);
      case [_, _, 'disable']:
        row['isActive'] = false;
      case [_, _, 'enable']:
        row['isActive'] = true;
      case ['items', _, 'subgroups']:
        (row['subgroups']! as List<Map<String, Object>>).add({'id': 'subgroup-${_nextStructureId++}', 'name': body['name'] as String});
      case ['items', _, 'type']:
        row.addAll(body.cast<String, Object>());
      case ['items', _, 'table-percentages']:
        row['showsTablePercentages'] = body['isOn'] as bool;
      case ['items', final itemId, 'tables', 'reorder']:
        tableOrders[itemId] = [for (final id in body['ids'] as List<dynamic>) id as String];
      case ['items', _, 'subgroups', final subgroupId] when request.method == 'DELETE':
        (row['subgroups']! as List<Map<String, Object>>).removeWhere((subgroup) => subgroup['id'] == subgroupId);
      case ['items', _, 'subgroups', final subgroupId]:
        (row['subgroups']! as List<Map<String, Object>>).singleWhere((subgroup) => subgroup['id'] == subgroupId)['name'] = body['name'] as String;
      default:
        row['name'] = body['name'] as String;
    }
    return _json({}, 200);
  }

  /// A choice of a list as the API answers it: its [id], its [name] and its [sign], offered unless it was stopped.
  static Map<String, Object> choice(String id, String name, {String sign = 'none', bool isOffered = true}) => {'id': id, 'name': name, 'sign': sign, 'isOffered': isOffered};

  /// A column as the API answers it, its key [key], its name or else what it holds.
  Map<String, Object> _column(String name, {String key = '', String holds = 'text', bool isRequired = false, bool showInReports = false, String listId = '', List<Map<String, Object>> choices = const []}) => {
    'id': 'column-${_nextStructureId++}',
    'key': key.isEmpty ? name : key,
    'name': name,
    'holds': holds,
    if (listId.isNotEmpty) 'listId': listId,
    'isRequired': isRequired,
    'showInReports': showInReports,
    'choices': choices,
  };

  /// The columns at the address [path], as the API holds them: a set's start as the date, the amount and what an entry of its kind usually keeps, in fields of its own.
  List<Map<String, Object>> columnsAt(String path) => columns.putIfAbsent(path, () => [
    _column('التاريخ', key: 'date', holds: 'entryDate', isRequired: true, showInReports: true),
    _column('المبلغ', key: 'amount', holds: 'entryAmount', isRequired: true, showInReports: true),
    if (path.contains('/contracts-set-of-')) _column('نوع الدفعة', key: 'agreement', holds: 'agreement'),
    if (path.contains('/set-of-') && !path.contains('item-capital')) _column('المورد', key: 'supplier', holds: 'supplier'),
    _column('الوصف', key: 'description', holds: 'description', showInReports: true),
    _column('الحساب', key: 'account', holds: 'account', isRequired: true),
    if (!path.contains('item-capital')) _column('طريقة الدفع', key: 'paymentMethod', holds: 'paymentMethod'),
    _column('المرفق', key: 'file', holds: 'file'),
  ]);

  /// Adds a column to the set whose columns are at the address [path], as the API holds it, its key [key] or else its [name], offering the [choices] of the list [listId].
  Map<String, Object> addColumn(
    String path,
    String name, {
    String key = '',
    String holds = 'text',
    bool isRequired = false,
    bool showInReports = false,
    String listId = '',
    List<Map<String, Object>> choices = const [],
  }) {
    final column = _column(name, key: key, holds: holds, isRequired: isRequired, showInReports: showInReports, listId: listId, choices: choices);
    columnsAt(path).add(column);
    return column;
  }

  /// The column of the set whose columns are at the address [path] that holds [holds].
  Map<String, Object> columnOf(String path, String holds) => columnsAt(path).singleWhere((column) => column['holds'] == holds);

  http.Response _answerColumns(http.Request request) {
    final segments = request.url.pathSegments;
    final path = segments.take(5).map((segment) => '/$segment').join();
    final rows = columnsAt(path);
    if (segments.last == 'use') {
      final use = columnUse[segments[5]] ?? (items: 0, entries: 0);
      return _json({'items': use.items, 'entries': use.entries}, 200);
    }
    if (request.method == 'GET') {
      return _json(rows, 200);
    }
    final body = _bodyOf(request);
    sentStructureChanges.add((_written(request), body));
    if (structureAnswer.status >= 300) {
      return _json({if (structureAnswer.code.isNotEmpty) 'code': structureAnswer.code, ...structureAnswerExtra}, structureAnswer.status);
    }
    if (segments.last == 'reorder') {
      final order = body['ids'] as List<dynamic>;
      rows.sort((first, second) => order.indexOf(first['id']).compareTo(order.indexOf(second['id'])));
    } else if (request.method == 'DELETE') {
      rows.removeWhere((column) => column['id'] == segments[5]);
    } else if (segments.length == 5) {
      addColumn(
        path,
        body['name'] as String,
        holds: body['holds'] as String,
        isRequired: body['isRequired'] as bool,
        showInReports: body['showInReports'] as bool,
        listId: body['listId'] as String? ?? '',
      );
    } else {
      rows.singleWhere((column) => column['id'] == segments[5]).addAll(body.cast<String, Object>());
    }
    return _json({}, 200);
  }

  /// Answers a request about a code by email as [codeAnswers] says, keeping what was sent; a confirmed address becomes [email] (redix-api #127).
  http.Response _answerCode(http.Request request) {
    final path = request.url.path;
    final body = _bodyOf(request);
    sentCodeRequests.add((path, body, request.headers['Accept-Language'] ?? ''));
    final answer = codeAnswers[path] ?? (status: path.endsWith('confirm') ? 204 : 202, code: '');
    if (path == '/me/email/confirm' && answer.status == 204) {
      email = body['email'] as String;
    }
    return answer.code.isEmpty ? http.Response('', answer.status) : _json({'code': answer.code}, answer.status);
  }

  /// Keeps the signed-in user's own name and mobile, unless [detailsAnswer] refuses them; a name left empty becomes their email (redix-api #190 D12).
  http.Response _keepDetails(http.Request request) {
    final body = _bodyOf(request);
    sentDetails.add(body);
    if (detailsAnswer.status >= 300) {
      return _json({'code': detailsAnswer.code}, detailsAnswer.status);
    }
    displayName = (body['displayName'] as String).isEmpty ? email : body['displayName'] as String;
    mobile = body['mobile'] as String;
    return http.Response('', detailsAnswer.status);
  }

  /// The media type the API gives a file named [fileName], by its extension, as it types a kept file.
  static String _contentTypeOf(String fileName) => switch (fileName.split('.').last.toLowerCase()) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    _ => 'application/octet-stream',
  };

  /// Adds a user to what the API holds.
  Map<String, Object> addUser(String displayName, {required String email, String mobile = '', String lastSeenAt = '1900-01-01T00:00:00Z'}) {
    final user = <String, Object>{
      'id': 'user-${users.length}',
      'displayName': displayName,
      'mobile': mobile,
      'email': email,
      'lastSeenAt': lastSeenAt,
      'projects': <Map<String, Object>>[],
    };
    users.add(user);
    return user;
  }

  /// Gives [user], as [addUser] answered them, [permissions] in the project [projectId], those not held already.
  void give(Map<String, Object> user, String projectId, List<String> permissions) {
    final project = projects.singleWhere((project) => project['id'] == projectId);
    final lines = user['projects'] as List<Map<String, Object>>;
    if (!lines.any((line) => line['projectId'] == projectId)) {
      lines.add({'projectId': projectId, 'name': project['name'] as String, 'isInactive': false, 'permissions': <String>[], 'unseenTables': <String>[]});
    }
    final line = lines.singleWhere((line) => line['projectId'] == projectId);
    final held = line['permissions']! as List<String>;
    held.addAll(permissions.where((permission) => !held.contains(permission)));
  }

  /// Makes [user], as [addUser] answered them, inactive in the project [projectId], as its manager's «تعطيل» does (redix-api #126 D1).
  void makeUserInactive(Map<String, Object> user, String projectId) => _lineOf(user, projectId)['isInactive'] = true;

  /// The line of [user] for the project [projectId].
  static Map<String, Object> _lineOf(Map<String, Object> user, String projectId) => (user['projects'] as List<Map<String, Object>>).singleWhere((line) => line['projectId'] == projectId);

  /// [user] as a project's list answers them: only that project's lines.
  Map<String, Object> _inProject(Map<String, Object> user, String projectId) => {
    ...user,
    'projects': (user['projects'] as List<Map<String, Object>>).where((line) => line['projectId'] == projectId).toList(),
  };

  http.Response _answerProjectUsers(http.Request request, String projectId) {
    final segments = request.url.pathSegments;
    if (request.method == 'GET') {
      final inProject = users.where((user) => (_inProject(user, projectId)['projects'] as List<Map<String, Object>>).isNotEmpty);
      return _json([for (final user in inProject) _inProject(user, projectId)], 200);
    }
    final body = _bodyOf(request);
    sentUserChanges.add((_written(request), body));
    if (userAnswer.status >= 300) {
      return _json({if (userAnswer.code.isNotEmpty) 'code': userAnswer.code}, userAnswer.status);
    }
    if (segments.length == 3) {
      final user = addUser(body['displayName'] as String, email: body['email'] as String, mobile: body['mobile'] as String);
      give(user, projectId, ['readProject', ...(body['permissions'] as List<dynamic>).cast<String>()]);
      (user['projects'] as List<Map<String, Object>>).singleWhere((line) => line['projectId'] == projectId)
        ..['roleName'] = body['roleName'] as String
        ..['unseenTables'] = (body['unseenTableIds'] as List<dynamic>).cast<String>().toList();
      return _json(_inProject(user, projectId), 201);
    }
    final user = users.singleWhere((user) => user['id'] == segments[3]);
    final lines = user['projects'] as List<Map<String, Object>>;
    if (segments.last == 'role-name') {
      lines.singleWhere((line) => line['projectId'] == projectId)['roleName'] = body['roleName'] as String;
    } else if (segments.last == 'disable' || segments.last == 'enable') {
      _lineOf(user, projectId)['isInactive'] = segments.last == 'disable';
    } else if (segments[4] == 'tables') {
      final unseen = _lineOf(user, projectId)['unseenTables']! as List<String>;
      for (final tableId in (body['tableIds'] as List<dynamic>).cast<String>()) {
        unseen.remove(tableId);
        if (body['seen'] != true) {
          unseen.add(tableId);
        }
      }
    } else if (request.method != 'DELETE') {
      give(user, projectId, [segments[5]]);
    } else if (segments[5] == 'readProject') {
      lines.removeWhere((line) => line['projectId'] == projectId);
    } else {
      final line = lines.singleWhere((line) => line['projectId'] == projectId);
      (line['permissions']! as List<String>).remove(segments[5]);
    }
    return _json(_inProject(user, projectId), 200);
  }

  http.Response _answerUsers(http.Request request) {
    if (request.method == 'GET') {
      return _json(users, 200);
    }
    final body = _bodyOf(request);
    sentUserChanges.add((_written(request), body));
    if (userAnswer.status >= 300) {
      return _json({if (userAnswer.code.isNotEmpty) 'code': userAnswer.code}, userAnswer.status);
    }
    final segments = request.url.pathSegments;
    final user = users.singleWhere((user) => user['id'] == segments[1])
      ..['displayName'] = body['displayName'] as String
      ..['mobile'] = body['mobile'] as String
      ..['email'] = body['email'] as String;
    return _json(user, 200);
  }

  /// Records the entry the app sent to the one route, or the change of one, and answers as [entryAnswer] says (redix-api #110).
  http.Response _recordEntry(http.Request request) {
    sentEntryPaths.add(_written(request));
    sentEntries.add(_bodyOf(request));
    return _json(entryAnswer.body, entryAnswer.status);
  }

  /// What the app sent [request] to: its path, with its query, led by its method when that is not POST, so a test sees a plain edit put and a delete deleted (redix-api #98).
  String _written(http.Request request) {
    final sent = request.url.hasQuery ? '${request.url.path}?${request.url.query}' : request.url.path;
    return request.method == 'POST' ? sent : '${request.method} $sent';
  }

  /// What [request] carries as JSON; nothing for a delete, which has no body.
  Map<String, dynamic> _bodyOf(http.Request request) => request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;

  /// Answers as bytes with no character set, as a JSON reply may arrive, so reading Arabic takes UTF-8 on the app's side.
  http.Response _json(Object body, int status) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'date': HttpDate.format(serverNow)});

  /// The server's clock as every answer says it, in its Date header: the phone's, [serverClockBehind] behind (redix-app #107).
  DateTime get serverNow => DateTime.now().toUtc().subtract(serverClockBehind);

  /// The zones a project may be in, as the API offers them: a few of its list.
  final timeZones = <Map<String, Object>>[
    {'name': 'Asia/Riyadh', 'wordKey': 'timeZone.riyadh', 'utcOffsetMinutes': 180},
    {'name': 'Asia/Shanghai', 'wordKey': 'timeZone.beijing', 'utcOffsetMinutes': 480},
    {'name': 'America/New_York', 'wordKey': 'timeZone.newYork', 'utcOffsetMinutes': -300},
  ];

  /// Adds a project waiting for the admin.
  void addRegistered(String name, {String managerName = 'ريم', String managerEmail = 'reem@example.com', String managerMobile = '0500000000', List<String> units = const ['الفلة الغربية'], String description = ''}) {
    registered.add({
      'id': 'registered-${registered.length}',
      'name': name,
      'startDate': '2026-11-05',
      'units': units,
      'managerName': managerName,
      'managerEmail': managerEmail,
      'managerMobile': managerMobile,
      'description': description,
    });
  }

  http.Response _answerRegistration(http.Request request) {
    final path = request.url.path;
    if (request.method == 'GET') {
      return _json(registered, 200);
    }
    final body = _bodyOf(request);
    sentRegistrations.add((path, body));
    if (registrationAnswer.status >= 300) {
      return _json({if (registrationAnswer.code.isNotEmpty) 'code': registrationAnswer.code}, registrationAnswer.status);
    }
    registered.removeWhere((project) => project['id'] == request.url.pathSegments[1]);
    return _json({}, 200);
  }

  http.Response _answerDefault(http.Request request) {
    final segments = request.url.pathSegments;
    sentProjectChanges.add((_written(request), _bodyOf(request)));
    if (projectAnswer.status >= 300) {
      return _json({if (projectAnswer.code.isNotEmpty) 'code': projectAnswer.code}, projectAnswer.status);
    }
    final removing = request.method == 'DELETE';
    defaultProjectId = removing ? '' : segments[1];
    return _json({'defaultProjectId': defaultProjectId}, 200);
  }

  /// What a removal took away, to put back where it was on its undo (redix-api #119).
  final _removed = <String, (List<Map<String, Object>>, int, Map<String, Object>)>{};

  Future<http.Response> _changeEntry(http.Request request) async {
    final segments = request.url.pathSegments;
    final action = request.method == 'DELETE' ? 'delete' : segments[4];
    sentEntryChanges.add((segments[3], action, _bodyOf(request)));
    await heldEntryChange.future;
    if (entryChangeAnswer.status >= 300) {
      return _json({'code': entryChangeAnswer.code}, entryChangeAnswer.status);
    }
    switch (action) {
      case 'submit':
        entryRows.singleWhere((row) => row['id'] == segments[3])['status'] = 'pendingApproval';
      case 'delete':
        for (final rows in [entryRows, movementRows]) {
          final index = rows.indexWhere((row) => row['id'] == segments[3]);
          if (index >= 0) {
            _removed[segments[3]] = (rows, index, rows.removeAt(index));
          }
        }
      case 'restore':
        final (rows, index, row) = _removed.remove(segments[3])!;
        rows.insert(index, row);
    }
    return _json(const <String, Object>{}, 200);
  }

  FutureOr<http.Response> _answerProjects(http.Request request) {
    final segments = request.url.pathSegments;
    if (segments.last == 'default') {
      return _answerDefault(request);
    }
    if (segments.length == 2 && segments[1] == 'registered' || segments.length == 3 && (segments[2] == 'approve' || segments[2] == 'reject')) {
      return _answerRegistration(request);
    }
    if (segments.length >= 3 && segments[2] == 'users') {
      return _answerProjectUsers(request, segments[1]);
    }
    if (segments.length >= 5 && segments[2] == 'column-sets') {
      return _answerColumns(request);
    }
    if (segments.length >= 3 && segments[2] == 'column-sets') {
      return _answerNamed(request, columnSets.putIfAbsent(segments[1], () => []));
    }
    if (segments.length >= 3 && segments[2] == 'lists') {
      return _answerNamed(request, lists.putIfAbsent(segments[1], () => []));
    }
    if (segments.length == 3 && segments[2] == 'entry-tables') {
      return _json(entryTablesOf(segments[1]), 200);
    }
    if (segments.length == 3 && segments[2] == 'tables') {
      return _json(entryTablesOf(segments[1], everyPartner: true), 200);
    }
    if (segments.length >= 3 && (segments[2] == 'categories' || segments[2] == 'items')) {
      return _answerStructure(request);
    }
    if (segments.length >= 3 && segments[2] == 'payment-methods') {
      return _answerPaymentMethods(request);
    }
    if (segments.length == 4 && segments[2] == 'accounts' && segments[3] == 'history') {
      return _answerAccountHistory(request);
    }
    if (segments.length >= 3 && segments[2] == 'accounts') {
      return _answerAccounts(request);
    }
    if (segments.length == 3 && segments[2] == 'transfers') {
      return _answerTransfer(request);
    }
    if (segments.length == 4 && segments[2] == 'partners' && segments[3] == 'history') {
      return _answerPartnerHistory(request);
    }
    if (segments.length == 4 && segments[2] == 'approvals' && segments[3] == 'history') {
      return _answerApprovalHistory(request);
    }
    if (segments.length == 3 && segments[2] == 'history') {
      return _answerProjectHistory(request);
    }
    if (segments.length >= 3 && segments[2] == 'partners' && segments.last != 'movements') {
      return _answerPartners(request);
    }
    if (segments.length == 4 && segments[2] == 'suppliers' && segments[3] == 'search') {
      return _searchSuppliers(request);
    }
    if (segments.length >= 3 && segments[2] == 'suppliers') {
      return _answerSuppliers(request);
    }
    if (segments.length >= 3 && segments[2] == 'contracts') {
      return _answerContracts(request);
    }
    if (request.method == 'POST' && segments.length == 3 && segments[2] == 'entries') {
      return _recordEntry(request);
    }
    if (segments.length == 3 && segments[2] == 'entries') {
      final take = int.tryParse(request.url.queryParameters['take'] ?? '') ?? 0;
      entryReads.add(take);
      entryQueries.add(request.url.queryParametersAll);
      final kept = [for (final row in entryRows) if (_searchKeeps(row, request.url)) _answeredRow(row, segments[1])];
      final before = request.url.queryParameters['before'] ?? '';
      final after = before.isEmpty ? 0 : entryRows.indexWhere((row) => row['id'] == before) + 1;
      if (before.isNotEmpty && after == 0) {
        return _json({'code': 'unknownEntry'}, 400);
      }
      final page = kept.where((row) => entryRows.indexWhere((entry) => entry['id'] == row['id']) >= after).toList();
      return heldEntries.future.then((_) => _json(take > 0 ? page.take(take).toList() : page, 200));
    }
    if (segments.length == 4 && segments[2] == 'entries' && segments[3] == 'count') {
      return _json({'shown': entryRows.where((row) => _searchKeeps(row, request.url)).length, 'seen': entryRows.length}, 200);
    }
    if (segments.length == 4 && segments[2] == 'entries' && request.method == 'GET' && entryDetails.containsKey(segments[3])) {
      return _json(entryDetails[segments[3]]!, 200);
    }
    if (segments.length == 5 && segments[2] == 'entries' && const ['submit', 'restore'].contains(segments[4]) || request.method == 'DELETE' && segments.length == 4 && segments[2] == 'entries') {
      return _changeEntry(request);
    }
    if (request.method == 'GET' && segments.length == 5 && segments[2] == 'entries' && segments[4] == 'row') {
      entryRowReads.add(segments[3]);
      final row = entryRows.where((row) => row['id'] == segments[3]).firstOrNull;
      return _json(row == null ? const {'code': 'notFound'} : _answeredRow(row, segments[1]), row == null ? 404 : 200);
    }
    if (const ['pdf', 'xlsx', 'json'].contains(segments.last)) {
      sentFileReads.add(request.url.toString().replaceFirst('${request.url.scheme}://${request.url.authority}', ''));
      return http.Response.bytes(const [37, 80, 68, 70], 200);
    }
    if (segments.length == 4 && segments[2] == 'periodic-reports' && segments[3] == 'next') {
      return _json({'number': periodicRows.length + 1, 'waiting': waiting(expensesCount: pendingEntries.length)}, 200);
    }
    if (segments.length == 4 && segments[2] == 'periodic-reports') {
      return _json(periodicAnswer, 200);
    }
    if (segments.length == 3 && segments[2] == 'periodic-reports') {
      if (request.method == 'POST') {
        periodicRows.insert(0, {'number': periodicRows.length + 1, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 100});
      }
      return _json(request.method == 'POST' ? periodicRows.first : periodicRows, 200);
    }
    if (segments.length == 3 && segments[2] == 'summary') {
      return heldSummary.future.then((_) => _json(summaryAnswer, 200));
    }
    if (segments.length == 5 && segments[2] == 'reports' && (segments[3] == 'items' || segments[3] == 'contracts')) {
      itemReportReads.add(request.url.path);
      return _json(itemReportAnswer, 200);
    }
    if (segments.length == 3 && segments[2] == 'capital') {
      return _json({'total': capitalTotal, 'partners': capitalLines}, 200);
    }
    if (segments.length == 5 && segments[2] == 'partners' && segments[4] == 'movements') {
      return _json(movementRows, 200);
    }
    if (segments.length == 4 && segments[2] == 'reconciliations' && segments[3] == 'latest') {
      return _json(reconciliationAnswer, 200);
    }
    if (segments.length >= 3 && segments[2] == 'reconciliations') {
      sentMoney.add((request.url.path, jsonDecode(request.body) as Map<String, dynamic>));
      return _json(moneyAnswer.status < 300 ? {'id': 'sent-${sentMoney.length}'} : {'code': moneyAnswer.code}, moneyAnswer.status);
    }
    if (segments.length == 5 && segments[2] == 'entries' && segments[4] == 'invoice') {
      sentInvoices.add((segments[3], jsonDecode(request.body) as Map<String, dynamic>));
      return _json(invoiceAnswer.status < 300 ? const <String, Object>{} : {'code': invoiceAnswer.code}, invoiceAnswer.status);
    }
    if (segments.length == 4 && segments[2] == 'entries' && segments[3] == 'pending') {
      return _json(pendingEntries, 200);
    }
    if (segments.length == 4 && segments[2] == 'entries' && segments[3] == 'approve') {
      final named = ((jsonDecode(request.body) as Map<String, dynamic>)['entryIds'] as List<dynamic>).cast<String>();
      sentApprovals.add(named);
      final failed = [for (final id in named) if (approvalFailures.containsKey(id)) {'entryId': id, 'code': approvalFailures[id]}];
      pendingEntries.removeWhere((entry) => named.contains(entry['id']) && !approvalFailures.containsKey(entry['id']));
      return _json({'approved': [for (final id in named) if (!approvalFailures.containsKey(id)) id], 'failed': failed}, 200);
    }
    if (segments.length == 5 && segments[2] == 'entries' && segments[4] == 'reject') {
      final reason = (jsonDecode(request.body) as Map<String, dynamic>)['reason'] as String;
      sentRejections.add((segments[3], reason));
      if (reason.trim().isEmpty) {
        return _json({'code': 'reasonRequired'}, 400);
      }
      pendingEntries.removeWhere((entry) => entry['id'] == segments[3]);
      return _json(const <String, Object>{}, 200);
    }
    if (request.method == 'PUT' && segments.length == 4 && segments[2] == 'entries') {
      return _recordEntry(request);
    }
    if (request.method == 'GET' && segments.length == 4 && segments[2] == 'entries' && segments[3] != 'mine') {
      return _json(const {'code': 'notFound'}, 404);
    }
    if (segments.length >= 3 && segments[2] == 'permission-requests') {
      final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
      final answer = permissionRequestAnswer;
      switch ((request.method, segments.length)) {
        case ('GET', 4):
          return _json(myPermissionRequest, 200);
        case ('GET', _):
          return _json(waitingPermissionRequests, 200);
        case ('POST', 3):
          sentPermissionRequests.add(body);
          return _json(answer.body, answer.status == 200 ? 201 : answer.status);
      }
      permissionDecisions.add((request.url.path, body));
      if (answer.status < 300) {
        waitingPermissionRequests.removeWhere((row) => row['id'] == segments[3]);
      }
      return _json(answer.body, answer.status);
    }
    if (segments.length == 3 && segments[2] == 'retrieve') {
      sentArchives.add((request.url.toString().replaceFirst('${request.url.scheme}://${request.url.authority}', ''), RegExp('filename="([^"]*)"').firstMatch(utf8.decode(request.bodyBytes, allowMalformed: true))?.group(1) ?? ''));
      return _json(retrieveAnswer.body, retrieveAnswer.status);
    }
    if (segments.length == 3 && segments[2] == 'project-file') {
      sentProjectFiles.add(('${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}', RegExp('filename="([^"]*)"').firstMatch(utf8.decode(request.bodyBytes, allowMalformed: true))?.group(1) ?? ''));
      return _json(projectFileAnswer.body, projectFileAnswer.status);
    }
    if (segments.length >= 3 && segments[2] == 'documents') {
      if (request.method == 'GET') {
        return _json(documentRows, 200);
      }
      if (request.method == 'DELETE') {
        sentDocuments.add((_written(request), const {}));
        documentRows.removeWhere((row) => row['id'] == segments[3]);
        return _json(const <String, Object>{}, 200);
      }
      final form = utf8.decode(request.bodyBytes, allowMalformed: true);
      String field(String name) => RegExp('name="$name"\r\n(?:[^\r]+\r\n)*\r\n([^\r]*)\r\n').firstMatch(form)?.group(1) ?? '';
      final fileName = RegExp('filename="([^"]*)"').firstMatch(form)?.group(1) ?? '';
      sentDocuments.add((request.url.path, {'name': field('name'), 'group': field('group'), 'file': fileName}));
      documentRows.add({
        'id': 'document-${_nextStructureId++}',
        'name': field('name'),
        'group': field('group'),
        'attachmentId': 'attachment-${_nextStructureId++}',
        'fileName': fileName,
        'contentType': 'application/octet-stream',
        'sizeBytes': 4,
        'uploadedAt': '2026-11-07T20:00:00Z',
      });
      return _json(const <String, Object>{}, 200);
    }
    if (segments.length == 4 && segments[2] == 'attachments' && request.method == 'GET') {
      if (segments[3] == 'attachment-pdf') {
        return http.Response.bytes(const [37, 80, 68, 70], 200, headers: {'content-type': 'application/pdf', 'content-disposition': "attachment; filename=invoice.pdf; filename*=UTF-8''%D9%81%D8%A7%D8%AA%D9%88%D8%B1%D8%A9.pdf"});
      }
      if (segments[3] == 'attachment-pdf-nameless') {
        return http.Response.bytes(const [37, 80, 68, 70], 200, headers: {'content-type': 'application/pdf', 'content-disposition': 'attachment; filename=invoice'});
      }
      return segments[3] == 'attachment-gone' ? http.Response('', 404) : http.Response.bytes(onePixelPng, 200, headers: {'content-type': 'image/png'});
    }
    if (segments.length >= 3 && segments[2] == 'attachments') {
      sentAttachments.add(latin1.decode(request.bodyBytes));
      sentAttachmentPaths.add(request.url.path);
      if (attachmentAnswer.status >= 300) {
        return _json({if (attachmentAnswer.code.isNotEmpty) 'code': attachmentAnswer.code}, attachmentAnswer.status);
      }
      final id = 'attachment-${_nextStructureId++}';
      keptAttachmentIds.add(id);
      final fileName = RegExp('filename="([^"]*)"').firstMatch(latin1.decode(request.bodyBytes))!.group(1)!;
      return _json({'id': id, 'fileName': fileName, 'contentType': _contentTypeOf(fileName)}, attachmentAnswer.status);
    }
    if (segments.length >= 3 && segments[2] == 'members') {
      return _json(members, 200);
    }
    if (request.method == 'GET') {
      return _json(projects, 200);
    }
    final body = _bodyOf(request);
    final path = request.url.path;
    sentProjectChanges.add((_written(request), body));
    if (projectAnswer.status >= 300) {
      return _json({if (projectAnswer.code.isNotEmpty) 'code': projectAnswer.code}, projectAnswer.status);
    }
    if (path == '/projects') {
      return _json(addProject(body['name'] as String, startDate: body['startDate'] as String, units: (body['units'] as List<dynamic>).cast<String>(), description: body['description'] as String), 201);
    }
    final project = projects.singleWhere((project) => project['id'] == request.url.pathSegments[1]);
    final units = project['units'] as List<Map<String, String>>;
    if (path.endsWith('/close')) {
      project['status'] = 'finished';
    } else if (path.endsWith('/time-zone')) {
      final zone = timeZones.singleWhere((zone) => zone['name'] == body['timeZone']);
      project['timeZone'] = zone['name']!;
      project['utcOffsetMinutes'] = zone['utcOffsetMinutes']!;
    } else if (path.endsWith('/description')) {
      project['description'] = (body['description'] as String).trim();
    } else if (segments.length == 2) {
      project['name'] = body['name'] as String;
    } else if (request.method == 'DELETE') {
      units.removeWhere((unit) => unit['id'] == segments[3]);
    } else if (segments.length == 4) {
      units.singleWhere((unit) => unit['id'] == segments[3])['name'] = body['name'] as String;
    } else {
      final unit = {'id': '${project['id']}-unit-${units.length}', 'name': body['name'] as String};
      units.add(unit);
    }
    return _json(project, 200);
  }
}

/// The id of no entry.
const emptyGuid = '00000000-0000-0000-0000-000000000000';

/// The words of [language] as the phone keeps them after an earlier start.
Map<String, Object> keptWords(String language) => {'words': jsonEncode({'language': language, 'etag': '"1"', 'words': wordsIn(language)})};

/// Starts the app on a phone in [locale], with [stored] in its secure storage and [preferences] kept, talking to [api].
Future<Session> pumpRedix(
  WidgetTester tester,
  FakeApi api, {
  Locale locale = const Locale('en'),
  Map<String, String> stored = const {},
  Map<String, Object> preferences = const {},
  FakePrompt? prompt,
  InvoiceCapture? capture,
  LocalStore? store,
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  FlutterSecureStorage.setMockInitialValues(Map.of(stored));
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  if (tester.view.physicalSize == const Size(2400, 1800)) {
    tester.view.physicalSize = const Size(2400, 7200);
    addTearDown(tester.view.resetPhysicalSize);
  }
  final session = Session(const FlutterSecureStorage(), Biometrics(prompt ?? FakePrompt()), store ?? MemoryStore());
  final language = AppLanguage();
  final localConfig = LocalConfig();
  await http.runWithClient(() async {
    await session.restore();
    await language.restore();
    await localConfig.restore();
    await tester.pumpWidget(RedixApp(session: session, language: language, localConfig: localConfig, capture: capture ?? FakeCapture()));
    await tester.pumpAndSettle();
  }, () => api.client);
  return session;
}

/// Puts the app behind another, as a person who leaves REDIX for WhatsApp does: each state the phone passes through, in order, as AppLifecycleListener requires.
Future<void> sendToBackground(WidgetTester tester, FakeApi api) => _passThrough(tester, api, [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);

/// Brings the app back to the screen from behind another, as a person returning to REDIX does (redix-api #126 R6).
Future<void> bringBack(WidgetTester tester, FakeApi api) => _passThrough(tester, api, [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);

Future<void> _passThrough(WidgetTester tester, FakeApi api, List<AppLifecycleState> states) => act(tester, api, () async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
});

/// Starts the app signed in, with [capture] as the phone's camera and files and [store] as its storage, and opens the first project from the list.
Future<void> openProject(WidgetTester tester, FakeApi api, {InvoiceCapture? capture, LocalStore? store}) async {
  await pumpRedix(tester, api, stored: {'session': keptSession}, capture: capture, store: store);
  await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
}

/// The id in the key of each widget keyed by [keyOf], in the order they show.
List<String> idsKeyedBy(Key Function(String id) keyOf) {
  final start = (keyOf('') as ValueKey<String>).value;
  return [for (final element in keyedBy(keyOf).evaluate()) (element.widget.key! as ValueKey<String>).value.substring(start.length)];
}

/// The pages of the home's Project settings, four buttons each (the owner, 11 Nov 2026).
final projectSettingPages = keyedBy(HomeScreen.settingsPagesKey);

/// Swipes the home's Project settings one page on, as a person does: toward the start of the reading line, so in Arabic the next page comes from the left; back a page
/// when [back].
Future<void> swipeProjectSettings(WidgetTester tester, {bool back = false}) async {
  await tester.ensureVisible(projectSettingPages);
  await tester.pumpAndSettle();
  final width = tester.getSize(projectSettingPages).width;
  final rightToLeft = Directionality.of(tester.element(projectSettingPages)) == TextDirection.rtl;
  await tester.drag(projectSettingPages, Offset((rightToLeft != back ? width : -width) * 0.8, 0));
  await tester.pumpAndSettle();
}

/// Swipes the home's Project settings page by page until the button keyed [key] shows: on to the last page, then back to the first. Left where it ends, showing [key]
/// whenever any page holds it, so a key still not found after it is on none of them. Nothing when it shows already or no Project settings are on screen.
Future<void> showProjectSetting(WidgetTester tester, Key key) async {
  for (final back in [false, true]) {
    for (var turn = 0; turn < 5 && find.byKey(key).evaluate().isEmpty && projectSettingPages.evaluate().isNotEmpty; turn++) {
      await swipeProjectSettings(tester, back: back);
    }
  }
}

/// Scrolls [target] into view. A button of the home's Project settings is brought in by scrolling their card, since scrolling the button itself would also turn
/// their pages and leave them between two.
Future<void> bringIntoView(WidgetTester tester, Finder target) async {
  final inSettings = find.descendant(of: projectSettingPages, matching: target).evaluate().isNotEmpty;
  await tester.ensureVisible(inSettings ? projectSettingPages : target);
  await tester.pumpAndSettle();
}

/// redix-app #98, D1: the form's error [errorKey] stands above the form's first field [fieldKey], shown on the screen.
void expectErrorAbove(WidgetTester tester, Key errorKey, Key fieldKey) {
  expect(find.byKey(errorKey).hitTestable(), findsOneWidget, reason: 'redix-app #98 R4: the error is brought into view');
  expect(tester.getTopLeft(find.byKey(errorKey)).dy, lessThan(tester.getTopLeft(find.byKey(fieldKey)).dy), reason: "redix-app #98: a form's error stands above its first field");
}

/// Opens the screen at [path] from the open project's home, as a Project settings button would, for a screen whose button is grayed until a later release while its
/// work stays (the owner, 12 Nov 2026): the VAT refund.
Future<void> openFromTheHome(WidgetTester tester, FakeApi api, String path, {String projectId = 'project-0'}) {
  final card = find.byKey(HomeScreen.cardKey(projectId));
  final project = tester.widget<ProjectSettingsCard>(card).project;
  return act(tester, api, () async => unawaited(GoRouter.of(tester.element(card)).push(path, extra: project)));
}

/// Taps the widget keyed [key], scrolled into view first; a button of the home's Project settings is swiped to first.
Future<void> scrollAndTap(WidgetTester tester, FakeApi api, Key key) async {
  await showProjectSetting(tester, key);
  await bringIntoView(tester, find.byKey(key));
  await act(tester, api, () => tester.tap(find.byKey(key)));
}

/// What is dragged to scroll a list's rows, as opposed to the search line over it, whose field scrolls its own text (redix-app #104).
final listRows = find.byKey(ApiListBody.rowsKey);

/// Opens a list's filter line from the title bar's filter icon (redix-app #104, version 3); nothing when it shows already.
Future<void> openFilters(WidgetTester tester, FakeApi api) async {
  if (tester.widget<IconButton>(find.byKey(SearchIcons.filtersKey)).isSelected != true) {
    await act(tester, api, () => tester.tap(find.byKey(SearchIcons.filtersKey)));
  }
}

/// Folds a list's filter line again, as the title bar's filter icon does.
Future<void> foldFilters(WidgetTester tester, FakeApi api) => act(tester, api, () => tester.tap(find.byKey(SearchIcons.filtersKey)));

/// Types [typed] in a list's search line, opening it from the title bar's search icon first, and waits as long as a line whose list the API searches pauses before
/// handing it on (findings row 210).
Future<void> searchFor(WidgetTester tester, FakeApi api, String typed) async {
  if (find.byKey(SearchLine.searchKey).evaluate().isEmpty) {
    await act(tester, api, () => tester.tap(find.byKey(SearchIcons.searchKey)));
  }
  await act(tester, api, () async {
    await tester.enterText(find.byKey(SearchLine.searchKey), typed);
    await tester.pump(SearchLine.apiPause);
  });
}

/// Opens Settings from the card of the open project [projectId].
Future<void> openSettings(WidgetTester tester, FakeApi api, {String projectId = 'project-0'}) async {
  await tester.ensureVisible(find.byKey(HomeScreen.sharedSettingsKey(projectId)));
  await tester.pumpAndSettle();
  await act(tester, api, () => tester.tap(find.byKey(HomeScreen.sharedSettingsKey(projectId))));
}

/// Swipes the row keyed [rowKey] from its end toward its start, as removing it does (redix-api #102): right to left in English, left to right in Arabic, over [share] of
/// its width, and lets the app run.
Future<void> swipeToAsk(WidgetTester tester, FakeApi api, Key rowKey, {double share = 0.8}) async {
  final row = find.byKey(rowKey.swipe);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  final width = tester.getSize(row).width * share;
  final towardStart = Directionality.of(tester.element(row)) == TextDirection.rtl ? width : -width;
  await act(tester, api, () => tester.drag(row, Offset(towardStart, 0)));
}

/// Swipes the row [rowKey] and confirms in the row what it asks, removing it (redix-api #119: a swipe asks in place).
Future<void> swipeToRemove(WidgetTester tester, FakeApi api, Key rowKey) async {
  await swipeToAsk(tester, api, rowKey);
  await act(tester, api, () => tester.tap(find.byKey(rowKey.confirm)));
}

/// Opens More info from the home of the open project [projectId] (redix-api 93; the owner, 9 Nov 2026).
Future<void> openProjectInfo(WidgetTester tester, FakeApi api, {String projectId = 'project-0'}) =>
    scrollAndTap(tester, api, HomeScreen.projectInfoKey(projectId));

/// Runs [action], a tap or going back, and lets the app run half a second, with its requests reaching [api], without waiting for it to settle: a screen shows a spinner,
/// which never settles, while [api] holds an answer back.
Future<void> actWhileWaiting(WidgetTester tester, FakeApi api, Future<void> Function() action) => http.runWithClient(() async {
  await action();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}, () => api.client);

/// Goes back with the phone's own back, as a person does in any language: it closes what is open, a sheet or a screen. tester.pageBack() taps the title bar's arrow,
/// which it finds by its English tooltip alone.
Future<void> pressBack(WidgetTester tester, FakeApi api) => act(tester, api, () => tester.binding.handlePopRoute());

/// Runs [action] and lets the app settle, with the app's requests reaching [api].
Future<void> act(WidgetTester tester, FakeApi api, Future<void> Function() action) => http.runWithClient(() async {
  await action();
  await tester.pumpAndSettle();
}, () => api.client);

/// Asks for a code to sign in as [login], on the sign-in screen (redix-api #190 R1).
Future<void> askForCode(WidgetTester tester, FakeApi api, {String login = 'b@example.com'}) => act(tester, api, () async {
  await tester.enterText(find.byKey(SignInScreen.loginKey), login);
  await tester.tap(find.byKey(SignInScreen.sendCodeKey));
});

/// Types [code] on the screen the code is typed on, and signs in.
Future<void> enterCode(WidgetTester tester, FakeApi api, {String code = '4829'}) => act(tester, api, () async {
  await tester.enterText(find.byKey(EmailCodeScreen.codeKey), code);
  await tester.tap(find.byKey(EmailCodeScreen.submitKey));
});

/// Signs in as [login] with the code its email brought, as a person does.
Future<void> signIn(WidgetTester tester, FakeApi api, {String login = 'b@example.com'}) async {
  await askForCode(tester, api, login: login);
  await enterCode(tester, api);
}

/// Opens the ⋮ keyed [menuKey] and chooses [itemKey] in it.
Future<void> chooseFromMenu(WidgetTester tester, FakeApi api, Key menuKey, Key itemKey) async {
  await tester.ensureVisible(find.byKey(menuKey));
  await act(tester, api, () => tester.tap(find.byKey(menuKey)));
  await act(tester, api, () => tester.tap(find.byKey(itemKey)));
}

/// Opens the [MemberPicker] keyed [pickerKey] and chooses [userId] in its list, nobody when that is empty, by tapping the choice's name: the part of the open list a tap reaches.
Future<void> chooseMember(WidgetTester tester, FakeApi api, Key pickerKey, String userId) async {
  await tester.ensureVisible(find.byKey(pickerKey.field));
  await act(tester, api, () => tester.tap(find.byKey(pickerKey.field)));
  await act(tester, api, () => tester.tap(find.byKey(MemberPicker.optionKey(userId).title).hitTestable()));
}

/// The color the frame of the entry [id]'s row is drawn in, which alone says where the entry stands (the owner, 9 Nov 2026).
AppColor frameOf(WidgetTester tester, String id) {
  final card = find.byKey(EntriesScreen.rowKey(id).card);
  final side = (tester.widget<Card>(card).shape! as RoundedRectangleBorder).side.color;
  return AppColor.values.firstWhere((role) => role.of(tester.element(card)) == side);
}

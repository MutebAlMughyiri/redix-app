// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';

import '../ui/part_keys.dart';
import 'movement_type.dart';

/// The keys of إضافة قيد and of the parts it is built of (UC-022, UC-027): every element and label has one a test finds it by, never its position (the owner,
/// 7 Nov 2026). They are a file of their own so the parts - the invoice section, a column's field, a contract's figures, an entry's actions - read them without
/// importing the screen they are part of (redix-api #230).
abstract final class AddEntryKeys {
  /// The button that opens the camera.
  static const cameraKey = Key('addEntry.camera');

  /// The button that opens the phone's files.
  static const filesKey = Key('addEntry.files');

  /// The picture of the file taken.
  static const invoicePictureKey = Key('addEntry.invoicePicture');

  /// The name of the file taken, or what to take.
  static const invoiceNameKey = Key('addEntry.invoiceName');

  /// The line that says why the file was not taken.
  static const invoiceMessageKey = Key('addEntry.invoiceMessage');

  /// The line of the file [attachmentId] on an entry read only, which opens it (redix-app #115, AC-49.10).
  static Key fileKey(String attachmentId) => Key('addEntry.file.$attachmentId');

  /// Why the entry being changed was rejected.
  static const rejectionKey = Key('addEntry.rejection');

  /// The table.
  static const tableKey = Key('addEntry.table');

  /// The supplier.
  static const supplierKey = Key('addEntry.supplier');

  /// What is wrong with it.
  static const supplierErrorKey = Key('addEntry.supplierError');

  /// What is known of that supplier.
  static const supplierDetailsKey = Key('addEntry.supplierDetails');

  /// The date.
  static const dateKey = Key('addEntry.date');

  /// «وقت الإدخال», when an opened entry was entered (findings row 416).
  static const enteredAtKey = Key('addEntry.enteredAt');

  /// «نوع الحركة».
  static const movementKey = Key('addEntry.movement');

  /// The choice of [movement] in it.
  static Key movementChoiceKey(MovementType movement) => Key('addEntry.movement.${movement.name}');

  /// What is wrong with it.
  static const movementErrorKey = Key('addEntry.movementError');

  /// The amount.
  static const amountKey = Key('addEntry.amount');

  /// The contract's value.
  static const valueKey = Key('addEntry.value');

  /// What was paid on the contract.
  static const paidKey = Key('addEntry.paid');

  /// What waits for approval on the contract, when anything does.
  static const pendingKey = Key('addEntry.pending');

  /// What remains of the contract after this payment.
  static const remainingKey = Key('addEntry.remaining');

  /// The bar of how much of the contract is reached.
  static const progressKey = Key('addEntry.progress');

  /// The warning that this payment goes beyond the contract's value.
  static const overrunKey = Key('addEntry.overrun');

  /// Inside the contract, on the switch of what a payment is.
  static const insideKey = Key('addEntry.inside');

  /// Outside the contract, on the same switch.
  static const outsideKey = Key('addEntry.outside');

  /// The line that says what outside the contract means.
  static const outsideExplainKey = Key('addEntry.outsideExplain');

  /// «الوصف», the entry's one description (redix-api #129 D1).
  static const descriptionKey = Key('addEntry.description');

  /// The button that sends it for approval.
  static const sendKey = Key('addEntry.send');

  /// The button that saves it as a draft.
  static const draftKey = Key('addEntry.draft');

  /// The line that says why it was refused.
  static const messageKey = Key('addEntry.message');

  /// The line that says a list the form needs, or the table's columns, could not be read.
  static const listMessageKey = Key('addEntry.listMessage');

  /// The button that reads them again.
  static const retryKey = Key('addEntry.retry');

  /// The field of the column [key] that keeps a value of its own (redix-api #129).
  static Key columnKey(String key) => Key('addEntry.column.$key');

  /// The section asking which table the entry goes into.
  static const forSectionKey = Key('addEntry.forSection');

  /// The section asking the table's columns.
  static const columnsSectionKey = Key('addEntry.columnsSection');

  /// The choice [choiceId] of the list column [key].
  static Key columnOptionKey(String key, String choiceId) => Key('addEntry.columnOption.$key.$choiceId');

  /// The choice of inside the contract or outside it.
  static const kindKey = Key('addEntry.kind');

  /// Where an entry read only stands, in its status's color (redix-app #90).
  static const statusKey = Key('addEntry.status');

  /// The button turning an entry read only into the form: تعديل, or تصحيح once rejected.
  static const changeKey = Key('addEntry.change');

  /// The line saying why an entry read only cannot be changed.
  static const cannotChangeKey = Key('addEntry.cannotChange');

  /// The button sending a draft read only for approval.
  static const sendDraftKey = Key('addEntry.sendDraft');

  /// The button removing an approved entry softly, which reads حذف (the owner, 9 Nov 2026; redix-api #119).
  static const removeKey = Key('addEntry.remove');

  /// «تعديل الوصف», changing the description alone, an approved entry's too, gray without «وصف القيود» (AC-50.2, redix-api findings row 525); its field is
  /// [PartKeys.field].
  static const describeKey = Key('addEntry.describe');

  /// The button approving an entry read only that waits, beside تعديل; grayed for whoever may not approve (the owner, 9 Nov 2026).
  static const approveKey = Key('addEntry.approve');

  /// The title bar's button sharing an entry read only (redix-app #83).
  static const shareKey = Key('addEntry.share');
}

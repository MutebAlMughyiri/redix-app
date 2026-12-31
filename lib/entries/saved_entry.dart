// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api.dart';
import 'dart:convert';

import 'entry_attachment.dart';
import 'entry_status.dart';
import 'movement_type.dart';

/// An entry as the API keeps it, whatever its table, read to fill Add entry when it is changed (UC-033, findings row 165, redix-api #110).
class SavedEntry {
  /// The entry as `GET /projects/{id}/entries/{entryId}` answers it.
  factory SavedEntry.fromJson(Map<String, dynamic> json) {
    final entry = json['entry'] as Map<String, dynamic>;
    final files = (json['attachments'] as List<dynamic>).cast<Map<String, dynamic>>();
    return SavedEntry._(
      tableId: json['tableId'] as String,
      status: EntryStatus.values.byName(entry['status'] as String),
      amount: (entry['amount'] as num).toDouble(),
      movement: MovementType.values.byName(entry['movement'] as String),
      date: DateTime.parse(entry['entryDate'] as String),
      description: entry['description'] as String,
      accountId: entry.text('accountId'),
      paymentMethodId: entry.text('paymentMethodId'),
      supplierId: entry.text('supplierId'),
      isOutsideContract: json['isOutsideContract'] as bool,
      attachments: [for (final file in files) EntryAttachment.fromJson(file)],
      columnValues: (jsonDecode(entry['columnValues'] as String) as Map<String, dynamic>).map((key, value) => MapEntry(key, '$value')),
      lastChange: json.count('lastChange'),
    );
  }

  /// An entry that could not be read.
  SavedEntry.none()
    : tableId = '',
      status = EntryStatus.draft,
      amount = 0,
      movement = MovementType.none,
      date = DateTime(1),
      description = '',
      accountId = '',
      paymentMethodId = '',
      supplierId = '',
      isOutsideContract = false,
      attachments = const [],
      columnValues = const {},
      lastChange = 0;

  SavedEntry._({
    required this.tableId,
    required this.status,
    required this.amount,
    required this.movement,
    required this.date,
    required this.description,
    required this.accountId,
    required this.paymentMethodId,
    required this.supplierId,
    required this.isOutsideContract,
    required this.attachments,
    required this.columnValues,
    required this.lastChange,
  });

  /// The table it went into, as the API names it (redix-api #110).
  final String tableId;

  /// Where it stands.
  final EntryStatus status;

  /// Its total as counted, below zero while it sets its table's minus column on (redix-api findings row 517 R3); typed above zero, so Add entry shows it unsigned.
  final double amount;

  /// «نوع الحركة» as it was chosen, none when its table does not ask it (redix-api #211 R6, D8).
  final MovementType movement;

  /// Its date.
  final DateTime date;

  /// «الوصف», what it says (redix-api #129).
  final String description;

  /// The account it moved money through; empty for none.
  final String accountId;

  /// How it was paid; empty when nobody said.
  final String paymentMethodId;

  /// Its supplier; empty when it names none.
  final String supplierId;

  /// True for a payment outside its contract.
  final bool isOutsideContract;

  /// Every file it holds, the oldest first, which its page lists (redix-app #115, AC-49.10); none when it has none.
  final List<EntryAttachment> attachments;

  /// Its first file, the one Add entry shows and sends again; empty when it has none.
  String get attachmentId => attachments.isEmpty ? '' : attachments.first.attachmentId;

  /// The values it keeps under its columns' keys (redix-api #129, R5).
  final Map<String, String> columnValues;

  /// Its last change as it was read, which a change of it sends back, so the API refuses the change when someone changed the entry since, or answers
  /// it as kept when it was sent again after its answer was lost (the owner, 28 Dec 2026); 0 from an API older than it.
  final int lastChange;

  /// True when nothing could be read.
  bool get isNone => tableId.isEmpty;

  /// What the figures of the contract [contractId] already hold of it: its amount once it waits or is approved inside that contract, otherwise nothing.
  double heldBy(String contractId) => tableId == contractId && !isOutsideContract && (status == EntryStatus.pendingApproval || status == EntryStatus.approved) ? amount : 0;
}

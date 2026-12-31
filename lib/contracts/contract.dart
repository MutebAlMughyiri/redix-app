// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:math';

import '../attachments/attachment.dart';
import '../words/word_getters.g.dart';

/// A contract of a project, as the API answers it. The API reckons what remains; the app only draws it.
class Contract {
  /// The contract the API describes in [json].
  Contract.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      itemId = json['itemId'] as String,
      name = json['name'] as String,
      itemName = json['itemName'] as String,
      value = (json['value'] as num).toDouble(),
      hasNoValue = json['hasNoValue'] as bool,
      unitPrice = (json['unitPrice'] as num).toDouble(),
      quantity = (json['quantity'] as num).toDouble(),
      notes = json['notes'] as String,
      paid = (json['paid'] as num).toDouble(),
      pending = (json['pending'] as num).toDouble(),
      remaining = (json['remaining'] as num).toDouble(),
      remainingAfterApproval = (json['remainingAfterApproval'] as num).toDouble(),
      isOverrun = json['isOverrun'] as bool,
      standingWordKey = json['standingWordKey'] as String,
      isActive = json['isActive'] as bool,
      documents = [for (final document in json['documents'] as List<dynamic>) Attachment.fromJson(document as Map<String, dynamic>)];

  /// No contract, for the dialog that adds one.
  Contract.none() : documents = [], id = '', itemId = '', name = '', itemName = '', value = 0, hasNoValue = false, unitPrice = 0, quantity = 0, notes = '', paid = 0, pending = 0, remaining = 0, remainingAfterApproval = 0, isOverrun = false, standingWordKey = '', isActive = true;

  /// The contract's id; empty for a contract not added yet.
  final String id;

  /// The item it is for.
  final String itemId;

  /// Its name, its table's: the item's own when its table has none (redix-api #197 R4).
  final String name;

  /// The item's name.
  final String itemName;

  /// What was promised; 0 while no value is set.
  final double value;

  /// Whether it has no value set yet, so its payments only add up, with no remaining and no alert (redix-api #197 R2).
  final bool hasNoValue;

  /// The price of one unit of work; 0 when not used.
  final double unitPrice;

  /// How many units of work; 0 when not used.
  final double quantity;

  /// Notes on the contract and its amendments; empty when none.
  final String notes;

  /// What has been paid inside the contract, which counts only once approved.
  final double paid;

  /// What waits for approval inside the contract, shown beside what was paid.
  final double pending;

  /// The value less what was paid, below zero once overrun; 0 for an open-value contract.
  final double remaining;

  /// What will remain once what waits for approval is approved, as the API works it out (findings row 297); 0 for an open-value contract.
  final double remainingAfterApproval;

  /// Whether what was paid goes beyond the value, which shows an alert.
  final bool isOverrun;

  /// The key of the word that says how it stands, as the API decides it (findings row 297).
  final String standingWordKey;

  /// False once disabled.
  final bool isActive;

  /// The documents it carries, in the order they were kept.
  final List<Attachment> documents;

  /// What would remain after the [payment] being typed, once what waits is approved too; 0 for an open-value contract. The API answers the same
  /// when it is saved.
  double remainingAfter(double payment) => hasNoValue ? 0 : remainingAfterApproval - payment;

  /// Whether the [payment] being typed, with what waits for approval, goes beyond the value, compared at the two decimals money keeps: a payment
  /// that brings what remains to exactly zero is no overrun, though the doubles it is worked out from differ in their last digit (redix-api #232 R3).
  bool isOverrunBy(double payment) => (remainingAfter(payment) * 100).round() < 0;

  /// Whether it is no contract: one not read yet, whose figures say nothing (redix-api findings row 637).
  bool get isNone => id.isEmpty;

  /// How much of the bar is filled, from 0 to 1: all of it for an open-value contract, which has nothing to reach.
  double get progress => hasNoValue || value == 0 ? 1 : min(1, paid / value);

  /// How much of the bar is filled once the [payment] being typed is added to what was paid and what waits, from 0 to 1, as [remainingAfter] counts it; all of it for
  /// an open-value contract.
  double progressAfter(double payment) => hasNoValue || value == 0 ? 1 : ((paid + pending + payment) / value).clamp(0.0, 1.0);
}

/// Which contracts the screen shows, each knowing its word and which contracts it keeps.
enum ContractFilter {
  /// Every contract.
  all(WordKey.contractsFilterAll),

  /// Those overrun.
  overrun(WordKey.contractsFilterOverrun),

  /// Those with no value set yet.
  noValue(WordKey.contractsFilterNoValue);

  const ContractFilter(this.wordKey);

  /// The key of the word that names this filter.
  final String wordKey;
}

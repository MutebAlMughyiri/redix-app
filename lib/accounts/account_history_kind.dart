// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/number_format.dart';
import '../words/word_fill.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'account_history.dart';

/// What a line of the account history says was done, each knowing its word, its icon and what fills the word (redix-app #89).
enum AccountHistoryKind {
  /// An account was added.
  accountCreated(WordKey.historyAccountCreated, Icons.add, _account),

  /// An account's name changed.
  accountChanged(WordKey.historyAccountChanged, Icons.edit_outlined, _change),

  /// An account was disabled.
  accountDisabled(WordKey.historyAccountDisabled, Icons.block, _account),

  /// A disabled account was enabled.
  accountEnabled(WordKey.historyAccountEnabled, Icons.check_circle_outline, _account),

  /// An account nothing named was deleted.
  accountDeleted(WordKey.historyAccountDeleted, Icons.delete_outline, _account),

  /// Someone else now holds an account, or nobody does.
  custodianChanged(WordKey.historyCustodianChanged, Icons.person_outline, _custodian),

  /// Money moved between two accounts.
  transfer(WordKey.historyTransfer, Icons.sync_alt, _transfer),

  /// An approved entry brought money into an account.
  entryIn(WordKey.historyEntryIn, Icons.done_all, _entry),

  /// An approved entry took money out of an account.
  entryOut(WordKey.historyEntryOut, Icons.done_all, _entry),

  /// The actual balances were counted.
  check(WordKey.historyCheck, Icons.balance_outlined, _check);

  const AccountHistoryKind(this.wordKey, this.icon, this.valuesOf);

  /// The key of the word that says it.
  final String wordKey;

  /// What shows beside it.
  final IconData icon;

  /// The values its word is filled with, read from a line of it.
  final List<String> Function(AccountHistoryLine line, Words words) valuesOf;

  /// True for an approved entry's line, which says who approved it.
  bool get isApproval => this == entryIn || this == entryOut;

  static List<String> _account(AccountHistoryLine line, Words words) => [line.account];

  static List<String> _change(AccountHistoryLine line, Words words) => [line.account, line.nameWas.isEmpty ? '' : words.historyNameWas.fill([line.nameWas])];

  static List<String> _custodian(AccountHistoryLine line, Words words) => [line.account, line.custodian.isEmpty ? words.accountsNoCustodian : line.custodian];

  static List<String> _transfer(AccountHistoryLine line, Words words) => [formatMoney(line.amount), line.account, line.otherAccount];

  static List<String> _entry(AccountHistoryLine line, Words words) => [...line.entryKinds.map((kind) => words.text(kind.wordKey)), formatMoney(line.amount), line.account];

  static List<String> _check(AccountHistoryLine line, Words words) => [formatMoney(line.amount)];
}

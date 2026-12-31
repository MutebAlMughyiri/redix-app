// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../auth/session.dart';
import '../entries/entry_kind.dart';
import '../format/date_format.dart';
import '../history/history_list.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import '../projects/project.dart';
import 'account_history_kind.dart';

/// One line of the account history, as the API answers it.
class AccountHistoryLine implements HistoryLine {
  /// The line the API describes in [json].
  AccountHistoryLine.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      at = momentOf(json['at'] as String),
      by = json['by'] as String,
      kind = AccountHistoryKind.values.byName(json['kind'] as String),
      account = json['account'] as String,
      otherAccount = json['otherAccount'] as String,
      amount = (json['amount'] as num).toDouble(),
      entryKinds = [...EntryKind.values.where((kind) => kind.name == json.text('entryKind'))],
      nameWas = json['nameWas'] as String,
      custodian = json['custodian'] as String;

  /// Its History row, which the next page starts after.
  @override
  final int id;

  /// When it was done, in UTC.
  @override
  final DateTime at;

  /// Who did it.
  final String by;

  /// What was done.
  final AccountHistoryKind kind;

  /// The account it names.
  final String account;

  /// A transfer's second account; empty otherwise.
  final String otherAccount;

  /// How much moved, or a check's counted total.
  final double amount;

  /// An entry's kind, for an entry's line; none otherwise, as the API sends it on an entry's line alone (redix-api findings row 727).
  final List<EntryKind> entryKinds;

  /// An account's name before it changed; empty otherwise.
  final String nameWas;

  /// Who holds an account now, for a custodian's change; empty when nobody does.
  final String custodian;

  @override
  IconData get icon => kind.icon;

  /// What it says, in [words].
  @override
  String textIn(Words words, Project project) => words.text(kind.wordKey).fill(kind.valuesOf(this, words));

  /// Who did it, in [words]: an approval says who approved it.
  @override
  String whoIn(Words words) => kind.isApproval ? words.historyApprovedBy.fill([by]) : by;
}

/// A project's account history, newest first, a page at a time (redix-app #89, R22): every account, or one, and everyone's lines, or the signed-in user's own.
class AccountHistory extends HistoryList<AccountHistoryLine> {
  /// The history of the accounts of the project [projectId], seen through [session].
  AccountHistory(Session session, String projectId) : super(session, '/projects/$projectId/accounts/history', 'account', AccountHistoryLine.fromJson);
}

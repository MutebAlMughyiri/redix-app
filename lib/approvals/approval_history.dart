// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../history/history_list.dart';
import '../words/word_fill.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import '../projects/project.dart';

/// What a line of the approval history says was decided, each knowing its word and its icon (the owner, 12 Nov 2026).
enum ApprovalHistoryKind {
  /// An entry was approved.
  approved(WordKey.historyEntryApproved, Icons.done_all),

  /// An entry was rejected, with a reason.
  rejected(WordKey.historyEntryRejected, Icons.close);

  const ApprovalHistoryKind(this.wordKey, this.icon);

  /// The key of the word that says it.
  final String wordKey;

  /// What shows beside it.
  final IconData icon;
}

/// One line of the approval history, as the API answers it.
class ApprovalHistoryLine implements HistoryLine {
  /// The line the API describes in [json].
  ApprovalHistoryLine.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      at = momentOf(json['at'] as String),
      by = json['by'] as String,
      kind = ApprovalHistoryKind.values.byName(json['kind'] as String),
      table = json['table'] as String,
      party = json['party'] as String,
      amount = (json['amount'] as num).toDouble(),
      reason = json['reason'] as String;

  /// Its History row, which the next page starts after.
  @override
  final int id;

  /// When it was decided, in UTC.
  @override
  final DateTime at;

  /// Who decided it.
  final String by;

  /// What was decided.
  final ApprovalHistoryKind kind;

  /// What names the entry, as its lists do (redix-api #193, R38).
  final String table;

  /// The entry's supplier or contractor; empty for none.
  final String party;

  /// The entry's amount.
  final double amount;

  /// A rejection's reason; empty for an approval.
  final String reason;

  @override
  IconData get icon => kind.icon;

  /// What it says, in [words]: what was decided on which entry, and a rejection's reason.
  @override
  String textIn(Words words, Project project) => words.text(kind.wordKey).fill([partsLine([table, party, formatMoney(amount)]), reason]);

  /// Who decided it and when, in [words]: an approval says who approved it.
  @override
  String whoIn(Words words) => kind == ApprovalHistoryKind.approved ? words.historyApprovedBy.fill([by]) : by;
}

/// A project's approval history, newest first, a page at a time (the owner, 12 Nov 2026): every decision or those on one kind of entry, everyone's or the signed-in user's own.
class ApprovalHistory extends HistoryList<ApprovalHistoryLine> {
  /// The approval history of the project [projectId], read through [session].
  ApprovalHistory(Session session, String projectId) : super(session, '/projects/$projectId/approvals/history', 'kind', ApprovalHistoryLine.fromJson);
}

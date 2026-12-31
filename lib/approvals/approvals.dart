// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api.dart';
import '../auth/session.dart';
import '../config/limit.dart';
import '../api/counts.dart';
import '../api/paged_list.dart';
import '../ui/reason_sheet.dart';
import 'pending_approval.dart';

/// What approving came to (UC-032): the word key of its refusal, empty once asked, and what it could not approve, by id, with the word key of why (findings row 691).
typedef ApprovalAnswer = ({String refusal, Map<String, String> failed});

/// What waits for a decision in a project (UC-031), and the way to decide it (UC-032).
class Approvals extends PagedList<PendingApproval> {
  /// The inbox of the project [projectId], seen through [session].
  Approvals(Session session, this.projectId)
    : counts = Counts(session, '/projects/$projectId/entries/pending/count', 'approvals'),
      super(session, '/projects/$projectId/entries/pending', 'approvals', PendingApproval.fromJson, (approval) => approval.id);

  /// The project whose entries these are.
  final String projectId;

  /// How many wait, and how many each filter keeps, by the filter's name (redix-api #235 D7).
  final Counts counts;

  /// Reads the first page and the counts beside it, so a decision counts again with the list.
  @override
  Future<void> load() async {
    await Future.wait([super.load(), counts.load()]);
  }

  /// Reads the first page for the screen opening, only the entry [focusId] when a notification names one, every entry when empty (UC-031).
  void openOn(String focusId) => loadOnOpen(asked: {'entry': focusId});

  /// Shows every entry again, where a notification showed one.
  Future<void> showAll() => readWith({'entry': ''});

  /// Approves the entries [ids], and answers what it came to.
  Future<ApprovalAnswer> approve(Iterable<String> ids) async {
    final answer = await changeAnswered('/projects/$projectId/entries/approve', {'entryIds': ids.toList()});
    return (
      refusal: answer.refusal,
      failed: {
        for (final failure in answer.body.list('failed'))
          (failure as Map<String, dynamic>)['entryId'] as String: refusalOf(failure, 'approvals'),
      },
    );
  }

  /// Rejects the entry [id], saying [reason]. Returns an empty string once rejected, otherwise the word key of the refusal, a reason the API would refuse refused here first (AC-19.1, redix-api #107 R2).
  Future<String> reject(String id, String reason) async {
    final refusal = refusalOfReason(reason, Limit.approvalReason, 'approvals');
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/entries/$id/reject', {'reason': reason});
  }
}

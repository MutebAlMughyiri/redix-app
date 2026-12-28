// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../api_list.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../ui/reason_sheet.dart';
import 'pending_approval.dart';

/// What approving came to (UC-032): the word key of its refusal, empty once asked, and what it could not approve, by id, with the word key of why (findings row 691).
typedef ApprovalAnswer = ({String refusal, Map<String, String> failed});

/// What waits for a decision in a project (UC-031), and the way to decide it (UC-032).
class Approvals extends ApiList<PendingApproval> {
  /// The inbox of the project [projectId], seen through [session].
  Approvals(Session session, this.projectId) : super(session, '/projects/$projectId/entries/pending', 'approvals', PendingApproval.fromJson);

  /// The project whose entries these are.
  final String projectId;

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

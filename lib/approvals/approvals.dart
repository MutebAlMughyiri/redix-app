// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../api_list.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../ui/reason_sheet.dart';
import 'pending_approval.dart';

/// What waits for a decision in a project (UC-031), and the way to decide it (UC-032).
class Approvals extends ApiList<PendingApproval> {
  /// The inbox of the project [projectId], seen through [session].
  Approvals(Session session, this.projectId) : super(session, '/projects/$projectId/entries/pending', 'approvals', PendingApproval.fromJson);

  /// The project whose entries these are.
  final String projectId;

  /// What the last [approve] could not approve, by id, with the word key of why.
  Map<String, String> get failed => {
    for (final failure in lastAnswer['failed'] as List<dynamic>? ?? const <dynamic>[])
      (failure as Map<String, dynamic>)['entryId'] as String: refusalOf(failure, 'approvals'),
  };

  /// Approves the entries [ids]. Returns an empty string once asked, otherwise the word key of the refusal; [failed] says what could not go.
  Future<String> approve(Iterable<String> ids) => change('/projects/$projectId/entries/approve', {'entryIds': ids.toList()});


  /// Rejects the entry [id], saying [reason]. Returns an empty string once rejected, otherwise the word key of the refusal, a reason the API would refuse refused here first (AC-19.1, redix-api #107 R2).
  Future<String> reject(String id, String reason) async {
    final refusal = refusalOfReason(reason, Limit.approvalReason, empty: 'approvals.reasonRequired', tooLong: 'approvals.reasonRequired');
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/entries/$id/reject', {'reason': reason});
  }
}

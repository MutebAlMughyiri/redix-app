// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../attachments/attachment_screen.dart';
import '../auth/permission.dart';
import '../entries/entry_status.dart';
import '../projects/project.dart';
import '../ui/act_once.dart';
import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../ui/reasoned_button.dart';
import '../words/words.dart';
import 'approval_details.dart';
import 'approvals_screen.dart';
import 'pending_approval.dart';
import '../ui/app_gap.dart';

/// An entry waiting for approval in Finance's inbox (UC-031, UC-032): its box to tick it among those approved together, its details, its file, and its Reject
/// and Approve, each gray with why for whoever may not (AC-19.1).
class ApprovalCard extends StatelessWidget {
  /// The card of [entry] in [project], ticked while [isSelected], answering a tick through [onSelected] and its buttons through [onApprove] and [onReject].
  const ApprovalCard({super.key, required this.entry, required this.project, required this.isSelected, required this.onSelected, required this.onApprove, required this.onReject});

  /// The entry waiting.
  final PendingApproval entry;

  /// The project it waits in, whose permissions say what may be done with it.
  final Project project;

  /// Whether it is ticked among those approved together.
  final bool isSelected;

  /// Called with whether it is ticked once its box is.
  final ValueChanged<bool> onSelected;

  /// Approves it.
  final VoidCallback onApprove;

  /// Asks why, then rejects it.
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final rejecting = project.refusal(Permission.rejectEntries, words);
    final approving = project.refusal(Permission.approveEntries, words);
    return Card.outlined(
      key: ApprovalsScreen.cardKey(entry.id),
      margin: const EdgeInsets.only(bottom: AppGap.small),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: EntryStatus.pendingApproval.sideIn(context)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  key: ApprovalsScreen.selectKey(entry.id),
                  value: isSelected,
                  onChanged: project.mayChange(Permission.approveEntries) ? (on) => onSelected(on == true) : null,
                ),
                Expanded(child: ApprovalDetails(entry: entry)),
              ],
            ),
            ActOnce(builder: (once) => Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (entry.hasFile)
                  TextButton(
                    key: ApprovalsScreen.fileKey(entry.id),
                    onPressed: () => context.push(AttachmentScreen.pathOf(project.id, entry.attachmentId, fileName: entry.fileName), extra: entry.contentType),
                    child: Text(words.approvalsOpenFile, key: ApprovalsScreen.fileKey(entry.id).label),
                  ),
                reasonedButton(OutlinedButton.new, ApprovalsScreen.rejectKey(entry.id), words.approvalsReject, once(onReject), reason: rejecting, style: OutlinedButton.styleFrom(foregroundColor: AppColor.refusal.of(context))),
                reasonedButton(FilledButton.new, ApprovalsScreen.approveKey(entry.id), words.approvalsApprove, once(onApprove), reason: approving),
              ],
            )),
          ],
        ),
      ),
    );
  }
}

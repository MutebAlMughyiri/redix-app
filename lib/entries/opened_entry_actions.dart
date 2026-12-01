// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../approvals/approvals.dart';
import '../projects/project.dart';
import '../ui/act_once.dart';
import '../ui/app_color.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'add_entry_screen.dart';
import 'entry_row.dart';
import 'opened_entry.dart';

/// What an entry read only offers at the bottom of Add entry (redix-app #90, D3, D4): تعديل, grayed with the reason where it cannot work; اعتماد beside it on a waiting
/// entry, grayed for whoever may not approve (the owner, 9 Nov 2026); a draft's إرسال للاعتماد; and حذف, which removes an approved entry softly, for whoever holds that
/// permission, asked in place (redix-api #119). Its keys stay [AddEntryScreen]'s (redix-api #148).
class OpenedEntryActions extends StatefulWidget {
  /// The actions on [row] of [project], approved through [approvals], sent or removed through [opened]; [onEdit] turns the screen to its form.
  const OpenedEntryActions({super.key, required this.row, required this.project, required this.approvals, required this.opened, required this.readAgain, required this.onEdit});

  /// The entry read only.
  final EntryRow row;

  /// The project the entry is in.
  final Project project;

  /// What waits for approval, which approving changes.
  final Approvals approvals;

  /// The entry as opened, which sends a draft, removes an entry and restores it.
  final OpenedEntry opened;

  /// Reads the list again once a removal is undone.
  final Future<void> Function() readAgain;

  /// Turns the screen from reading to its form, for تعديل.
  final VoidCallback onEdit;

  @override
  State<OpenedEntryActions> createState() => _OpenedEntryActionsState();
}

class _OpenedEntryActionsState extends State<OpenedEntryActions> {
  var _askingRemove = false;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final row = widget.row;
    final mayRemove = row.isApproved && widget.project.mayRemoveApprovedEntries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ActOnce(builder: (once) => Row(
          spacing: 8,
          children: [
            Expanded(
              flex: 2,
              child: FilledButton(
                key: AddEntryScreen.changeKey,
                onPressed: once(row.mayChange ? widget.onEdit : null),
                child: Text(row.isRejected ? words.entriesFix : words.entriesEdit, key: AddEntryScreen.changeKey.label),
              ),
            ),
            if (row.isPending)
              Expanded(
                child: FilledButton.tonal(key: AddEntryScreen.approveKey, onPressed: once(widget.project.mayApproveEntries ? () => _approve(row) : null), child: Text(words.approvalsApprove, key: AddEntryScreen.approveKey.label)),
              ),
            if (row.isDraft && row.mayChange) Expanded(child: OutlinedButton(key: AddEntryScreen.sendDraftKey, onPressed: once(_sendDraft), child: Text(words.entriesSend, key: AddEntryScreen.sendDraftKey.label))),
            if (mayRemove && !_askingRemove)
              Expanded(
                child: OutlinedButton(key: AddEntryScreen.removeKey, onPressed: once(() => setState(() => _askingRemove = true)), child: Text(words.entriesRemove, key: AddEntryScreen.removeKey.label)),
              ),
          ],
        )),
        if (mayRemove && _askingRemove) _removeQuestion(words),
        if (!row.mayChange) Text(words.text('expenses.${row.changeRefusal}'), key: AddEntryScreen.cannotChangeKey, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  /// Approves [row] as Approvals does, then goes back to the list, which reads itself again (findings row 207); what the API could not approve shows why, and the page stays.
  Future<void> _approve(EntryRow row) async {
    final refusal = await showRefusalOf(context, widget.approvals.approve([row.id]));
    if (refusal.isNotEmpty || !mounted) {
      return;
    }
    final failed = widget.approvals.failed[row.id] ?? '';
    if (failed.isNotEmpty) {
      showMessage(ScaffoldMessenger.of(context), Words.of(context), failed);
      return;
    }
    context.pop(true);
  }

  /// حذف asked in place, where its button was, never in a window over the screen (redix-api #119): حذف and إلغاء.
  Widget _removeQuestion(Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(words.entriesRemoveQuestion, key: AddEntryScreen.removeKey.question),
      ActOnce(builder: (once) => Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton(
              key: AddEntryScreen.removeKey.confirm,
              style: FilledButton.styleFrom(backgroundColor: AppColor.refusal.of(context)),
              onPressed: once(_remove),
              child: Text(words.swipeRemove, key: AddEntryScreen.removeKey.confirm.label),
            ),
          ),
          Expanded(child: OutlinedButton(key: AddEntryScreen.removeKey.cancel, onPressed: once(() => setState(() => _askingRemove = false)), child: Text(words.commonCancel, key: AddEntryScreen.removeKey.cancel.label))),
        ],
      )),
    ],
  );

  /// Removes the approved entry read only (redix-api #119), goes back to the list, which reads itself again, and offers تراجع in the bar; what the API refused shows why, and the
  /// page stays.
  Future<void> _remove() async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final opened = widget.opened;
    final readAgain = widget.readAgain;
    final refusal = await showRefusalOf(context, opened.remove());
    if (!mounted) {
      return;
    }
    if (refusal.isNotEmpty) {
      setState(() => _askingRemove = false);
      return;
    }
    context.pop(true);
    showMessage(messenger, words, 'swipe.removed', actionLabel: words.commonUndo, duration: SwipeToRemove.undoTime, onAction: () async {
      final undone = await opened.restore();
      if (undone.isNotEmpty) {
        showMessage(messenger, words, undone);
        return;
      }
      await readAgain();
    });
  }

  Future<void> _sendDraft() async {
    final refusal = await showRefusalOf(context, widget.opened.send());
    if (refusal.isEmpty && mounted) {
      context.pop(true);
    }
  }
}

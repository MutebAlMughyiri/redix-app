// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../auth/permission.dart';
import '../approvals/approvals.dart';
import '../projects/project.dart';
import '../ui/act_once.dart';
import '../ui/reasoned_button.dart';
import '../ui/app_color.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'add_entry_keys.dart';
import 'entry_description_dialog.dart';
import 'entry_row.dart';
import 'opened_entry.dart';

/// What an entry read only offers at the bottom of Add entry (redix-app #90, D3, D4): تعديل, grayed with the reason where it cannot work; اعتماد beside it on a waiting
/// entry (the owner, 9 Nov 2026); a draft's إرسال للاعتماد; حذف, which deletes it, or removes an approved one softly (redix-api #119), asked in place; and under them
/// تعديل الوصف (AC-50.2, redix-api findings row 525). Each is gray with its reason without its permission (redix-api #208 R1, R6). Its keys stay Add entry's,
/// [AddEntryKeys] (redix-api #148, #230).
class OpenedEntryActions extends StatefulWidget {
  /// The actions on the entry [opened] holds, of [project], approved through [approvals], sent or removed through [opened]; [onEdit] turns the screen to its
  /// form.
  const OpenedEntryActions({super.key, required this.project, required this.approvals, required this.opened, required this.restore, required this.readAgain, required this.description, required this.onEdit});

  /// The project the entry is in.
  final Project project;

  /// What waits for approval, which approving changes.
  final Approvals approvals;

  /// The entry as opened, which sends a draft and removes an entry.
  final OpenedEntry opened;

  /// Brings back an entry removed here, from the bar after its page has closed, so through an owner that outlives the page (findings row 684).
  final Future<String> Function(EntryRow entry) restore;

  /// Reads the list again once a removal is undone.
  final Future<void> Function() readAgain;

  /// The description the screen shows, which تعديل الوصف starts from and sets once kept.
  final TextEditingController description;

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
    final row = widget.opened.value;
    final project = widget.project;
    final approving = project.refusal(Permission.approveEntries, words);
    final changing = row.mayChange ? '' : words.text(refusalKeyOf(row.changeRefusal, 'expenses'));
    final unsent = project.refusal(Permission.sendEntries, words);
    final sending = unsent.isNotEmpty ? unsent : changing;
    final removing = row.removalRefusal(project, words);
    final describing = row.descriptionRefusal(project, words);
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
                key: AddEntryKeys.changeKey,
                onPressed: once(row.mayChange ? widget.onEdit : null),
                child: Text(row.isRejected ? words.entriesFix : words.entriesEdit, key: AddEntryKeys.changeKey.label),
              ),
            ),
            if (row.isPending)
              Expanded(
                child: reasonedButton(FilledButton.tonal, AddEntryKeys.approveKey, words.approvalsApprove, once(() => _approve(row)), reason: approving),
              ),
            if (row.isDraft)
              Expanded(
                child: reasonedButton(OutlinedButton.new, AddEntryKeys.sendDraftKey, words.entriesSend, once(_sendDraft), reason: sending),
              ),
            if (!_askingRemove)
              Expanded(
                child: reasonedButton(OutlinedButton.new, AddEntryKeys.removeKey, words.entriesRemove, once(() => setState(() => _askingRemove = true)), reason: removing),
              ),
          ],
        )),
        if (_askingRemove) _removeQuestion(words),
        reasonedButton(OutlinedButton.new, AddEntryKeys.describeKey, words.entriesEditDescription, () => showDialog<void>(context: context, builder: (_) => EntryDescriptionDialog(opened: widget.opened, description: widget.description)), reason: describing),
        if (!row.mayChange) Text(changing, key: AddEntryKeys.cannotChangeKey, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  /// Approves [row] as Approvals does, then goes back to the list, which reads itself again (findings row 207); what the API could not approve shows why, and the page stays.
  Future<void> _approve(EntryRow row) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final approval = await widget.approvals.approve([row.id]);
    if (approval.refusal.isNotEmpty) {
      showMessage(messenger, words, approval.refusal);
      return;
    }
    if (!mounted) {
      return;
    }
    final failed = approval.failed[row.id] ?? '';
    if (failed.isNotEmpty) {
      showMessage(messenger, words, failed);
      return;
    }
    context.pop(true);
  }

  /// حذف asked in place, where its button was, never in a window over the screen (redix-api #119): حذف and إلغاء.
  Widget _removeQuestion(Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(words.entriesRemoveQuestion, key: AddEntryKeys.removeKey.question),
      ActOnce(builder: (once) => Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton(
              key: AddEntryKeys.removeKey.confirm,
              style: AppColor.removing(context),
              onPressed: once(_remove),
              child: Text(words.swipeRemove, key: AddEntryKeys.removeKey.confirm.label),
            ),
          ),
          Expanded(child: OutlinedButton(key: AddEntryKeys.removeKey.cancel, onPressed: once(() => setState(() => _askingRemove = false)), child: Text(words.commonCancel, key: AddEntryKeys.removeKey.cancel.label))),
        ],
      )),
    ],
  );

  /// Removes the entry read only, goes back to the list, which reads itself again, and offers تراجع in the bar for an approved one whoever may restore it (redix-api #119,
  /// #208 R5); what the API refused shows why, and the page stays.
  Future<void> _remove() async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final opened = widget.opened;
    final entry = opened.value;
    final restore = widget.restore;
    final readAgain = widget.readAgain;
    final mayRestore = entry.mayRestoreIn(widget.project);
    final refusal = await showRefusalOf(context, opened.remove());
    if (!mounted) {
      return;
    }
    if (refusal.isNotEmpty) {
      setState(() => _askingRemove = false);
      return;
    }
    context.pop(true);
    if (!mayRestore) {
      showMessage(messenger, words, 'swipe.removed');
      return;
    }
    showMessage(messenger, words, 'swipe.removed', actionLabel: words.commonUndo, duration: SwipeToRemove.undoTime, onAction: () async {
      final undone = await restore(entry);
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

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/auth/permission.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';

import '../support/entry_steps.dart';
import '../support/given.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// An approved entry of a new manager, who holds the removal when [removes], standing on the entry's page.
Future<({Person manager, String entry})> onApproved(PatrolIntegrationTester $, {bool removes = true, bool restores = false}) async {
  final manager = await Given.manager();
  final entry = await Given.entry(manager);
  await Given.entriesApproved(manager, [entry]);
  await Given.ticked(manager, [if (removes) Permission.removeApprovedEntries, if (restores) Permission.restoreEntries], by: manager);
  await $.onTheHome(manager);
  await $.tapOn(EntriesScreen.rowKey(entry));
  await $.reach($(AddEntryScreen.statusKey));
  return (manager: manager, entry: entry);
}

void main() {
  phoneClass('Remove an approved entry (redix-api #119)', () {
    phoneCase('AC-50.1: whoever holds the removal removes an approved entry by حذف, and it leaves the list', ($) async {
      final made = await onApproved($);
      await $.tapOn(AddEntryScreen.removeKey);
      await $.tapOn(AddEntryScreen.removeKey.confirm);
      await $.gone($(AddEntryScreen.removeKey.confirm));
      await $.gone($(EntriesScreen.rowKey(made.entry)));
      expect((await Given.entries(made.manager)).map((entry) => entry['id']), isNot(contains(made.entry)));
    });

    phoneCase("findings row 201: the home's fifth entry, removed while someone records another, is the one removed", ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager);
      await Given.entriesApproved(manager, [entry]);
      await Given.ticked(manager, [Permission.removeApprovedEntries], by: manager);
      for (var newer = 1; newer < 5; newer++) {
        await Given.entry(manager);
      }
      await $.onTheHome(manager);
      await $.tapOn(EntriesScreen.rowKey(entry));
      await $.reach($(AddEntryScreen.statusKey));
      final recorded = await Given.entry(manager);
      await $.tapOn(AddEntryScreen.removeKey);
      await $.tapOn(AddEntryScreen.removeKey.confirm);
      await $.gone($(AddEntryScreen.removeKey.confirm));
      final ids = (await Given.entries(manager)).map((row) => row['id']).toList();
      expect((ids.contains(entry), ids.contains(recorded), ids.length), (false, true, 5));
    });

    phoneCase('redix-api #119, #208 R5: حذف asks in place, and تراجع in the bar brings the entry back to the list for whoever restores entries', ($) async {
      final made = await onApproved($, restores: true);
      await $.tapOn(AddEntryScreen.removeKey);
      await $.reach($(AddEntryScreen.removeKey.question));
      await $.tapOn(AddEntryScreen.removeKey.confirm);
      await $.gone($(EntriesScreen.rowKey(made.entry)));
      await $.tapOn(messageKeyOf('swipe.removed').icon);
      await $.reach($(EntriesScreen.rowKey(made.entry)));
      expect((await Given.entries(made.manager)).map((entry) => entry['id']), contains(made.entry));
    });

    phoneCase('redix-api #119: تراجع with no network says there is no connection, and the entry stays removed', ($) async {
      final made = await onApproved($, restores: true);
      await $.tapOn(AddEntryScreen.removeKey);
      await $.tapOn(AddEntryScreen.removeKey.confirm);
      await $.gone($(EntriesScreen.rowKey(made.entry)));
      await Pc.cutNetwork();
      await $.tapOn(messageKeyOf('swipe.removed').icon);
      await $.messageShows('entries.noConnection');
      await Pc.restoreNetwork();
      expect((await Given.entries(made.manager)).map((entry) => entry['id']), isNot(contains(made.entry)));
    });

    phoneCase("AC-50.2, redix-api findings row 525: «تعديل الوصف» changes an approved entry's description alone, which it keeps approved and shows", ($) async {
      final made = await onApproved($, removes: false);
      final description = 'الدفعة الثانية ${Given.unique()}';
      await $.tapOn(AddEntryScreen.describeKey);
      await $.fill(AddEntryScreen.describeKey.field, description);
      await $.tapOn(ChangeDialog.saveKey);
      await $.gone($(ChangeDialog.dialogKey));
      final kept = (await Given.entries(made.manager)).firstWhere((entry) => entry['id'] == made.entry);
      expect((kept['description'], kept['status'], $.typed(AddEntryScreen.descriptionKey)), (description, 'approved', description));
    });

    phoneCase('redix-api findings row 525, #208 R1: without «وصف القيود» تعديل الوصف stands gray, saying it needs that permission, and the description stays', ($) async {
      final manager = await Given.manager();
      final member = await Given.member(manager, permissions: [Permission.recordEntries, Permission.chargeAnyAccount]);
      final entry = await Given.entry(member, accountId: await Given.account(manager), notes: 'الدفعة الأولى');
      await $.onTheEntry(member, entry);
      await $.reach($(AddEntryScreen.describeKey));
      final reason = $.tester.widget<Tooltip>(find.ancestor(of: find.byKey(AddEntryScreen.describeKey), matching: find.byType(Tooltip)).first).message;
      expect(($.isEnabled(AddEntryScreen.describeKey), reason), (false, Permission.describeEntries.lackedIn($.words)));
      await $.tester.tap(find.byKey(AddEntryScreen.describeKey), warnIfMissed: false);
      expect(($(ChangeDialog.dialogKey).exists, $.typed(AddEntryScreen.descriptionKey)), (false, 'الدفعة الأولى'));
    });

    phoneCase('redix-api #119: إلغاء in the row puts it back, and nothing is removed', ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager);
      await Given.entriesApproved(manager, [entry]);
      await Given.ticked(manager, [Permission.removeApprovedEntries], by: manager);
      await $.onTheHome(manager);
      await $.swipeToAsk(EntriesScreen.rowKey(entry));
      await $.tapOn(EntriesScreen.rowKey(entry).cancel);
      await $.reach($(EntriesScreen.rowKey(entry).bar));
      expect((await Given.entries(manager)).map((row) => row['id']), contains(entry));
    });

    phoneCase('AC-50.1, redix-api #208 R1: without the removal an approved entry holds حذف gray, even to whoever approves', ($) async {
      await onApproved($, removes: false);
      await $.reach($(AddEntryScreen.removeKey));
      expect($.isEnabled(AddEntryScreen.removeKey), isFalse);
    });

    phoneCase('AC-50.1: whoever holds the removal swipes an approved entry off the list', ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager);
      await Given.entriesApproved(manager, [entry]);
      await Given.ticked(manager, [Permission.removeApprovedEntries], by: manager);
      await $.onTheHome(manager);
      await $.swipeAway(EntriesScreen.rowKey(entry));
      await $.gone($(EntriesScreen.rowKey(entry)));
    });

    phoneCase('AC-50.1: without the removal an approved entry on the list shows no red bar', ($) async {
      final manager = await Given.manager();
      final entry = await Given.entry(manager);
      await Given.entriesApproved(manager, [entry]);
      await $.onTheHome(manager);
      await $.reach($(EntriesScreen.rowKey(entry)));
      expect($(EntriesScreen.rowKey(entry).bar), findsNothing);
    });

    phoneCase('redix-api #208 D29: without restoreEntries the removal says so with no تراجع', ($) async {
      final made = await onApproved($);
      await $.tapOn(AddEntryScreen.removeKey);
      await $.tapOn(AddEntryScreen.removeKey.confirm);
      await $.gone($(EntriesScreen.rowKey(made.entry)));
      await $.messageShows('swipe.removed');
      expect($(messageKeyOf('swipe.removed').icon), findsNothing);
    });
  });
}

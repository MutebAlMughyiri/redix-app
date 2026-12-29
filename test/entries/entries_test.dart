// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/attachments/attachment_screen.dart';
import 'package:redix/entries/add_entry_keys.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:redix/ui/search_line.dart';
import 'package:redix/ui/search_icons.dart';
import 'package:redix/home/home_screen.dart';


import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/swipe_to_remove.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/offline/waiting_screen.dart';
import 'package:redix/ui/app_color.dart';

import '../app_harness.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/offline/outbox.dart';

void main() {
  /// What the row of the entry [id] says: its title, then its details.
  String rowText(WidgetTester tester, String id) => '${text(tester, EntriesScreen.rowKey(id).title)} · ${text(tester, EntriesScreen.detailsKey(id))}';

  Future<FakeApi> openHome(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = field, String status = 'active', MemoryStore? store}) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, status: status, units: ['الفلة الغربية']);
    arrange(api);
    await openProject(tester, api, store: store);
    return api;
  }

  Future<FakeApi> openEntries(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = field, String status = 'active', MemoryStore? store}) async {
    final api = await openHome(tester, arrange, permissions: permissions, status: status, store: store);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
    return api;
  }

  Future<void> openActions(WidgetTester tester, FakeApi api, String id) => act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey(id))));

  testWidgets('AC-22.1, R1, R2, R3, R15: the home lists the project\'s latest five entries by anyone under القيود, someone else\'s saying who entered it, and counts none of mine waiting or rejected', (tester) async {
    await openHome(tester, (api) {
      api
        ..addEntry(status: 'draft')
        ..addEntry()
        ..addEntry(status: 'rejected', rejectionReason: 'الصورة غير واضحة')
        ..addEntry(status: 'approved')
        ..addEntry(isMine: false)
        ..addEntry(isMine: false, status: 'approved');
    });

    expect(text(tester, HomeScreen.entriesHeadingKey('project-0')), 'en entries.title');
    expect(find.textContaining('en entries.pendingApproval ·'), findsNothing);
    expect(find.textContaining('en entries.rejected ·'), findsNothing);
    for (final shown in ['entry-5', 'entry-4', 'entry-3', 'entry-2', 'entry-1']) {
      expect(find.byKey(EntriesScreen.rowKey(shown)), findsOneWidget, reason: shown);
    }
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
    expect([for (final shown in ['entry-5', 'entry-4', 'entry-3', 'entry-2', 'entry-1']) rowText(tester, shown).contains('en entries.enteredBy')], [true, true, false, false, false]);
    expect(rowText(tester, 'entry-2'), isNot(contains('الصورة غير واضحة')), reason: 'the owner, 9 Nov 2026: the reason shows once the entry is opened');
  });

  testWidgets('the owner, 9 Nov 2026: a row says where it stands by its frame alone, orange waiting, red rejected, teal a draft and plain once approved, with no status words and no reason', (tester) async {
    await openHome(tester, (api) {
      api
        ..addEntry()
        ..addEntry(status: 'rejected', rejectionReason: 'الصورة غير واضحة')
        ..addEntry(status: 'approved')
        ..addEntry(status: 'draft');
    });

    expect([for (final id in ['entry-0', 'entry-1', 'entry-2', 'entry-3']) frameOf(tester, id)], [AppColor.waiting, AppColor.refusal, AppColor.frame, AppColor.brand]);
    for (final id in ['entry-0', 'entry-1', 'entry-2', 'entry-3']) {
      for (final word in ['en entries.pendingApproval', 'en entries.rejected', 'en entries.draft', 'الصورة غير واضحة']) {
        expect(rowText(tester, id), isNot(contains(word)), reason: '$id: $word');
      }
    }
  });

  testWidgets('redix-app #88: in a finished project no entry shows the red bar, since nothing is deleted in it', (tester) async {
    await openEntries(tester, (api) => api.addEntry(status: 'draft'), status: 'finished');

    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsNothing);
  });

  testWidgets('R3, R14: with no entries of their own the home still lists the project\'s, and with none at all says so under its heading', (tester) async {
    await openHome(tester, (api) => api.addEntry(isMine: false));

    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
    expect(find.byKey(HomeScreen.searchEntriesKey('project-0')), findsOneWidget);
  });

  testWidgets('the home shows a spinner under القيود while its entries are first read, and the rows once they come', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A', permissions: field, units: ['الفلة الغربية'])
      ..addEntry()
      ..heldEntries = Completer<void>();
    await pumpRedix(tester, api, stored: {'session': keptSession});
    await actWhileWaiting(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));

    expect(find.byKey(HomeScreen.entriesLoadingKey), findsOneWidget);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);

    api.heldEntries.complete();
    await act(tester, api, () async {});

    expect(find.byKey(HomeScreen.entriesLoadingKey), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
  });

  testWidgets('R14: a project with no entries keeps its heading and its search, says it has none, and offers no Show more', (tester) async {
    await openHome(tester, (api) {});

    expect(text(tester, HomeScreen.entriesHeadingKey('project-0')), 'en entries.title');
    expect(text(tester, HomeScreen.entriesEmptyKey('project-0')), 'en entries.empty');
    expect(find.byKey(HomeScreen.searchEntriesKey('project-0')), findsOneWidget);
    expect(find.byKey(HomeScreen.moreEntriesKey('project-0')), findsNothing);
  });

  testWidgets('the owner, 12 Nov 2026: everyone sees all entries from the start, قيودي off, and قيودي keeps their own', (tester) async {
    final api = await openEntries(tester, (api) {
      api
        ..addEntry()
        ..addEntry(isMine: false);
    });

    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
    expect(find.byKey(EntriesScreen.rowKey('entry-1')), findsOneWidget);
    expect(api.entryQueries.last.containsKey('mine'), isFalse);
    await openFilters(tester, api);
    expect(tester.widget<FilterChip>(find.byKey(EntriesScreen.mineKey)).selected, isFalse);

    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.mineKey)));

    expect(find.byKey(EntriesScreen.rowKey('entry-1')), findsNothing);
    expect(api.entryQueries.last['mine'], ['true']);
  });

  testWidgets('the owner, 9 Nov 2026: whoever approves finds اعتماد beside Edit on a waiting entry read only, and approving it there approves it and goes back to the list', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(), permissions: managerAndFinance);
    await openActions(tester, api, 'entry-0');
    expect(tester.widget<Text>(find.byKey(AddEntryKeys.approveKey.label)).data, 'en approvals.approve');
    expect(find.byKey(AddEntryKeys.changeKey), findsOneWidget);

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.approveKey)));

    expect(api.sentApprovals.single, ['entry-0']);
    expect(find.byKey(AddEntryKeys.approveKey), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
  });

  testWidgets('findings row 207: approving an entry read only reads the list once, by the screen gone back to', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(), permissions: managerAndFinance);
    await openActions(tester, api, 'entry-0');
    final readsBefore = api.entryReads.length;

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.approveKey)));

    expect(api.entryReads.sublist(readsBefore), hasLength(1));
  });

  testWidgets("redix-api #119, findings row 201: حذف removes the approved entry read only, by its own id while someone records another, and goes back to the list without it", (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');
    api.addEntry(isMine: false);

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));

    expect((api.sentEntryChanges.single.$1, api.sentEntryChanges.single.$2), ('entry-0', 'delete'));
    expect(find.byKey(AddEntryKeys.removeKey), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-1')), findsOneWidget);
  });

  testWidgets("findings row 201: an entry that cannot be read shows no status and offers nothing, rather than another entry's", (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: managerAndFinance);
    api.entryRows.clear();

    await openActions(tester, api, 'entry-0');

    expect(find.byKey(AddEntryKeys.statusKey), findsNothing);
    expect(find.byKey(AddEntryKeys.changeKey), findsNothing);
    expect(find.byKey(AddEntryKeys.shareKey), findsNothing);
  });

  testWidgets('the owner, 9 Nov 2026: without Approve entries, اعتماد on a waiting entry shows grayed', (tester) async {
    final field_ = await openEntries(tester, (api) => api.addEntry());
    await openActions(tester, field_, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.approveKey), isFalse);
    expect(field_.sentApprovals, isEmpty);
  });

  testWidgets('the owner, 9 Nov 2026: اعتماد on a draft or an approved entry is not offered, even to whoever approves', (tester) async {
    final api = await openEntries(tester, (api) => api..addEntry(status: 'draft')..addEntry(status: 'approved'), permissions: managerAndFinance);
    await openActions(tester, api, 'entry-0');
    expect(find.byKey(AddEntryKeys.approveKey), findsNothing);
    await act(tester, api, () => tester.pageBack());

    await openActions(tester, api, 'entry-1');
    expect(find.byKey(AddEntryKeys.approveKey), findsNothing);
  });

  testWidgets('the owner, 9 Nov 2026: an approval the API refuses for that entry says why, and the entry stays open', (tester) async {
    final api = await openEntries(tester, (api) => api..addEntry()..approvalFailures['entry-0'] = 'entryNotPending', permissions: managerAndFinance);
    await openActions(tester, api, 'entry-0');

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.approveKey)));

    expect(text(tester, messageKeyOf('approvals.entryNotPending').label), 'en approvals.entryNotPending');
    expect(find.byKey(AddEntryKeys.approveKey), findsOneWidget);
  });

  testWidgets('a draft of their own can be changed, sent or swiped away', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'));
    expect(find.byKey(EntriesScreen.rowKey('entry-0').swipe), findsOneWidget);

    await openActions(tester, api, 'entry-0');
    expect(find.byKey(AddEntryKeys.changeKey), findsOneWidget);
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.sendDraftKey)));

    expect(api.sentEntryChanges.single.$2, 'submit');
    expect(frameOf(tester, 'entry-0'), AppColor.waiting);
  });

  testWidgets('redix-app #90 D4, redix-api findings row 398: one\'s own entry waiting for a decision offers the field Edit grayed, saying it waits, as the API says', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry());

    await openActions(tester, api, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.changeKey), isFalse);
    expect(tester.widget<Text>(find.byKey(AddEntryKeys.cannotChangeKey)).data, 'en expenses.entryWaitingForDecision');
    expect(find.byKey(EntriesScreen.rowKey('entry-0').swipe), findsNothing);
  });

  testWidgets('findings row 402: opening an entry to change it reads its tables once', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'));
    api.sentReads.clear();

    await openActions(tester, api, 'entry-0');

    expect(api.sentReads.where((path) => path == '/projects/project-0/entry-tables'), hasLength(1));
  });

  testWidgets('Finance can change what waits, and what someone else entered', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(isMine: false), permissions: managerAndFinance);

    await openActions(tester, api, 'entry-0');

    expect(find.byKey(AddEntryKeys.changeKey), findsOneWidget);
  });

  testWidgets('redix-app #90 D4: someone else\'s entry offers the field Edit grayed', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft', isMine: false));

    await openActions(tester, api, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.changeKey), isFalse);
  });

  testWidgets('redix-api #119, #208 R1: what is approved cannot be changed, and حذف works only for whoever holds the removal, gray for anyone else', (tester) async {
    final field_ = await openEntries(tester, (api) => api.addEntry(status: 'approved'));
    await openActions(tester, field_, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.changeKey), isFalse);
    expect(tester.widget<Text>(find.byKey(AddEntryKeys.cannotChangeKey)).data, 'en expenses.entryApproved');
    expect(isEnabled(tester, AddEntryKeys.removeKey), isFalse);
  });

  testWidgets('redix-api #119, #208 R1: approving entries is not removing them, so Finance without the removal finds حذف gray', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: managerAndFinance);

    await openActions(tester, api, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.removeKey), isFalse);
  });

  testWidgets('the owner, 9 Nov 2026: there is no Refresh button, and pulling the list down reads the entries again', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry());
    expect(find.byIcon(Icons.refresh), findsNothing);

    api.entryRows.single['status'] = 'approved';
    await act(tester, api, () => tester.drag(listRows, const Offset(0, 500)));
    expect(frameOf(tester, 'entry-0'), AppColor.frame);

    api.entryRows.single['status'] = 'draft';
    await act(tester, api, () => tester.drag(listRows, const Offset(0, 500)));
    expect(frameOf(tester, 'entry-0'), AppColor.brand);
  });

  testWidgets('redix-api #119: a removal being sent cannot be sent again: its button is disabled until the answer comes', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');
    api.heldEntryChange = Completer<void>();

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));

    await act(tester, api, () async {
      await tester.tap(find.byKey(AddEntryKeys.removeKey.confirm));
      await tester.pump();
      await tester.tap(find.byKey(AddEntryKeys.removeKey.confirm), warnIfMissed: false);
    });

    expect(tester.widget<FilledButton>(find.byKey(AddEntryKeys.removeKey.confirm)).onPressed, isNull);
    await act(tester, api, () async => api.heldEntryChange.complete());
    expect(api.sentEntryChanges.length, 1);
  });

  testWidgets('redix-api #119 (the owner, 12 Nov 2026): حذف on the page asks in place, with no window, and إلغاء brings the buttons back, sending nothing', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(tester.widget<Text>(find.byKey(AddEntryKeys.removeKey.question)).data, 'en entries.removeQuestion');
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.cancel)));
    expect(find.byKey(AddEntryKeys.removeKey), findsOneWidget);
    expect(api.sentEntryChanges, isEmpty);
  });

  testWidgets('redix-api #119: an approved entry removed on its page comes back from the bar, and the list shows it again', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);

    await act(tester, api, () => tester.tap(find.byKey(messageKeyOf('swipe.removed').icon)));

    expect(api.sentEntryChanges.map((change) => change.$2), ['delete', 'restore']);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
  });

  testWidgets('redix-api #119: a swipe asks in the row, with no window, and إلغاء puts the row back, sending nothing', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'));

    await swipeToAsk(tester, api, EntriesScreen.rowKey('entry-0'));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(tester.widget<Text>(find.byKey(EntriesScreen.rowKey('entry-0').question.label)).data, 'en swipe.question');
    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-0').cancel)));
    expect(find.byKey(EntriesScreen.rowKey('entry-0').question), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsOneWidget);
    expect(api.sentEntryChanges, isEmpty);
  });

  testWidgets('redix-api #119: an approved entry swiped away comes back from the bar; a draft, deleted for good, offers no undo', (tester) async {
    final api = await openEntries(tester, (api) => api
      ..addEntry(status: 'approved')
      ..addEntry(status: 'draft'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));
    expect(find.byKey(messageKeyOf('swipe.removed').icon), findsOneWidget);
    await act(tester, api, () => tester.tap(find.byKey(messageKeyOf('swipe.removed').icon)));
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-1'));
    expect(find.byKey(messageKeyOf('swipe.removed')), findsNothing);
    expect(api.sentEntryChanges.map((change) => change.$2), ['delete', 'restore', 'delete']);
  });

  testWidgets('redix-api #119: an undo the API refuses says why, and the entry stays removed', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

    api.entryChangeAnswer = (status: 409, code: 'notRemoved');
    await act(tester, api, () => tester.tap(find.byKey(messageKeyOf('swipe.removed').icon)));

    expect(find.byKey(messageKeyOf('entries.notRemoved')), findsOneWidget);
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
  });

  testWidgets('redix-api #119: a tap away from the question closes it, and nothing is removed', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await swipeToAsk(tester, api, EntriesScreen.rowKey('entry-0'));
    expect(find.byKey(EntriesScreen.rowKey('entry-0').question), findsOneWidget);

    await act(tester, api, () => tester.tapAt(const Offset(8, 8)));

    expect(find.byKey(EntriesScreen.rowKey('entry-0').question), findsNothing);
    expect(api.sentEntryChanges, isEmpty);
  });

  test('a row whose removal cannot be undone answers no refusal from its undo', () async => expect(await SwipeToRemove.noUndo(), ''));

  testWidgets('redix-api #119: a refused removal stays open, saying why', (tester) async {
    final api = await openEntries(tester, (api) {
      api
        ..addEntry(status: 'approved')
        ..entryChangeAnswer = (status: 403, code: 'notYourEntry');
    }, permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');

    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));

    expect(text(tester, messageKeyOf('entries.notYourEntry').label), 'en entries.notYourEntry');
    expect(find.byKey(AddEntryKeys.removeKey), findsOneWidget);
  });

  testWidgets('redix-api #102, redix-app #88: a swipe deletes a draft with no question, and the red bar shows it can', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'));
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsOneWidget);

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(api.sentEntryChanges.single.$2, 'delete');
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
  });

  testWidgets('redix-api #102: the home\'s latest entries swipe away too', (tester) async {
    final api = await openHome(tester, (api) => api.addEntry(status: 'draft'));
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsOneWidget);

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

    expect(api.sentEntryChanges.single.$2, 'delete');
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
  });

  testWidgets('redix-api #119: an approved entry shows no red bar to Finance without the removal', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: managerAndFinance);

    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsNothing);
    expect(api.sentEntryChanges, isEmpty);
  });

  testWidgets('AC-50.1, redix-api #119: an approved entry swipes away for whoever holds the removal', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsOneWidget);

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

    expect(api.sentEntryChanges.single.$2, 'delete');
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
  });

  testWidgets('findings row 189: a swipe that removes an entry on the home reads the figures again, so the waiting count is right at once', (tester) async {
    final api = await openHome(tester, (api) => api.addEntry(status: 'draft'));
    api.sentReads.clear();

    await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

    expect(api.sentReads, contains('/projects/project-0/summary'));
  });

  for (final status in ['draft', 'pendingApproval', 'rejected']) {
    testWidgets('a bill that is $status, not approved, is removed by a swipe, then it leaves the list', (tester) async {
      final api = await openEntries(tester, (api) => api.addEntry(status: status, rejectionReason: status == 'rejected' ? 'الصورة غير واضحة' : ''), permissions: managerAndFinance);

      await swipeToRemove(tester, api, EntriesScreen.rowKey('entry-0'));

      expect((api.sentEntryChanges.single.$1, api.sentEntryChanges.single.$2), ('entry-0', 'delete'));
      expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
    });
  }

  testWidgets('redix-api #119: an approved bill cannot be changed, and whoever holds the removal removes it by حذف, so it leaves the list', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').swipe), findsOneWidget);
    await openActions(tester, api, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.changeKey), isFalse);
    expect(tester.widget<Text>(find.byKey(AddEntryKeys.removeKey.label)).data, 'en entries.remove');
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));

    expect((api.sentEntryChanges.single.$1, api.sentEntryChanges.single.$2), ('entry-0', 'delete'));
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsNothing);
  });

  testWidgets('without Delete entries a bill does not swipe and shows no red bar, though it can still be changed', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'), permissions: [for (final permission in field) if (permission != 'deleteEntries') permission]);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').swipe), findsNothing);
    expect(find.byKey(EntriesScreen.rowKey('entry-0').bar), findsNothing);
    await openActions(tester, api, 'entry-0');

    expect(find.byKey(AddEntryKeys.changeKey), findsOneWidget);
  });

  testWidgets('UC-070: a change with no answer within the configured time ends as no connection, and the bill stays', (tester) async {
    config.apply({'requestTimeoutSeconds': '10', 'fileTimeoutSeconds': '120'});
    addTearDown(() => config.apply({}));
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'));
    api.heldEntryChange = Completer<void>();

    await act(tester, api, () async {
      await tester.drag(find.byKey(EntriesScreen.rowKey('entry-0').swipe), const Offset(-600, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EntriesScreen.rowKey('entry-0').confirm));
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    expect(text(tester, messageKeyOf('entries.noConnection').label), 'en entries.noConnection');
    expect(find.byKey(EntriesScreen.rowKey('entry-0')), findsOneWidget);
    api.heldEntryChange.complete();
  });

  testWidgets('a finished project changes nothing', (tester) async {
    final api = await openEntries(tester, (api) => api.addEntry(status: 'draft'), status: 'finished');

    expect(find.byKey(EntriesScreen.rowKey('entry-0').swipe), findsNothing);
    await openActions(tester, api, 'entry-0');

    expect(isEnabled(tester, AddEntryKeys.changeKey), isFalse);
  });

  testWidgets("redix-app #122 R8: coming back from an entry opened on the home reads nothing when nothing was changed there, and the home's figures after a change, so it shows at once", (tester) async {
    final api = await openHome(tester, (api) => api.addEntry(status: 'approved'), permissions: [...managerAndFinance, 'removeApprovedEntries', 'restoreEntries']);
    await openActions(tester, api, 'entry-0');
    api.sentReads.clear();
    await act(tester, api, () => tester.pageBack());

    expect(api.sentReads, isEmpty);

    await openActions(tester, api, 'entry-0');
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey)));
    await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.removeKey.confirm)));

    expect(api.sentReads, contains('/projects/project-0/summary'));
    expect(api.sentReads, contains('/projects'));
  });

  testWidgets('an answer that is not one entry opens the entry as unknown, and nothing escapes (findings row 184)', (tester) async {
    final api = await openHome(tester, (api) {
      api
        ..addEntry(status: 'rejected', rejectionReason: 'الصورة غير واضحة')
        ..entryDetails['entry-0'] = const <Object>[];
    });

    await openActions(tester, api, 'entry-0');

    expect(tester.takeException(), isNull);
    expect(text(tester, ScreenTitle.titleKey), 'en entries.numberOf 1', reason: 'redix-api #128, AC-54.4: the page is titled by its number');
  });

  group('AC-19.1: fixing a rejected entry', () {
    /// A file of the entry as its own route answers it under `attachments` (redix-app #115, AC-49.10).
    Map<String, Object> fileOf(String attachmentId, {String role = 'invoice', String fileName = 'invoice.png', String contentType = 'image/png', String uploadedAt = '2026-11-05T09:00:00'}) =>
        {'attachmentId': attachmentId, 'role': role, 'fileName': fileName, 'contentType': contentType, 'uploadedAt': uploadedAt};

    Future<FakeApi> openRejected(WidgetTester tester, {bool change = true, String attachmentId = 'attachment-1', List<Map<String, Object>> moreFiles = const [], num amount = 1150, MemoryStore? store}) async {
      final api = await openEntries(tester, store: store, (api) {
        final item = api.addItem(api.addCategory('project-0', 'التشطيب'), 'بند اللياسة', tables: ['مواد']);
        final supplier = api.addSupplier('project-0', 'شركة A', vatNumber: '300000000000003');
        final method = api.addPaymentMethod('project-0', 'شبكة');
        final account = api.addAccount('project-0', 'عهدتي', type: 'cashCustody', isMine: true);
        api
          ..addEntry(status: 'rejected', rejectionReason: 'الصورة غير واضحة')
          ..entryDetails['entry-0'] = {
            'tableId': FakeApi.firstTableOf(item),
            'entry': {'id': 'entry-0', 'kind': 'purchase', 'status': 'rejected', 'entryDate': '2026-11-05', 'amount': amount, 'movement': amount < 0 ? 'minus' : 'plus', 'accountId': account['id']!, 'description': 'دفعة أولى', 'columnValues': '{}', 'paymentMethodId': method['id']!, 'supplierId': supplier['id']!},
            'isOutsideContract': false,
            'attachments': [fileOf(attachmentId), ...moreFiles],
          };
      });
      await openActions(tester, api, 'entry-0');
      if (change) {
        await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.changeKey)));
      }
      return api;
    }

    String typed(WidgetTester tester, Key key) => tester.widget<TextField>(find.byKey(key)).controller!.text;

    testWidgets('redix-app #90 (the owner, 9 Nov 2026: "let me show all entered details en read mode"): a tap opens the entry read only, its photo and every value as it was filled, with no way to type or take another file', (tester) async {
      await openRejected(tester, change: false);

      expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en entries.numberOf 1');
      expect(tester.widget<Text>(find.byKey(AddEntryKeys.statusKey)).data, 'en entries.rejected');
      expect(find.byKey(AddEntryKeys.invoicePictureKey), findsOneWidget);
      expect(find.byKey(AddEntryKeys.cameraKey), findsNothing);
      expect(find.byKey(AddEntryKeys.filesKey), findsNothing);
      await tester.tap(find.byKey(AddEntryKeys.amountKey), warnIfMissed: false);
      await tester.pump();
      expect(holdsFocus(AddEntryKeys.amountKey), isFalse, reason: 'read only, a field takes no finger');
      expect(typed(tester, AddEntryKeys.amountKey), '1150');
      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
    });

    /// Goes back from the entry opened read only and opens it again with no network, so it is read from what the phone kept.
    Future<void> openAgainWithNoNetwork(WidgetTester tester, FakeApi api) async {
      await act(tester, api, () => tester.pageBack());
      api.online = false;
      await openActions(tester, api, 'entry-0');
    }

    testWidgets('redix-api #126: an entry an earlier version kept on the phone, in a shape this one does not read, opens with nothing filled when the network is gone, and nothing escapes', (tester) async {
      final store = MemoryStore();
      final api = await openRejected(tester, change: false, store: store);
      await store.write('copies', '/projects/project-0/entries/entry-0', jsonEncode({...api.entryDetails['entry-0']! as Map<String, Object>}..remove('isOutsideContract')));

      await openAgainWithNoNetwork(tester, api);

      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en entries.numberOf 1');
      expect(find.byKey(AddEntryKeys.columnsSectionKey), findsNothing);
    });

    testWidgets('redix-api #126: an entry kept on the phone in the shape this version reads opens filled when the network is gone', (tester) async {
      final api = await openRejected(tester, change: false, store: MemoryStore());

      await openAgainWithNoNetwork(tester, api);

      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
    });

    testWidgets('redix-api #119 D4, UC-013: a saved entry of money taken out opens with «سحب مبلغ» chosen and its amount typed above zero, and is sent again as one', (tester) async {
      final api = await openRejected(tester, amount: -320);

      expect(tester.widget<RadioGroup<MovementType>>(find.byKey(AddEntryKeys.movementKey)).groupValue, MovementType.minus);
      expect(typed(tester, AddEntryKeys.amountKey), '320');
      await tester.ensureVisible(find.byKey(AddEntryKeys.sendKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.sendKey)));
      final sent = api.sentEntries.single;
      expect((sent['movement'], sent['amount']), ('minus', 320));
    });

    testWidgets('redix-api #129 D1: a saved entry opens with its description in «الوصف»', (tester) async {
      await openRejected(tester);

      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
    });

    testWidgets('redix-app #115 AC-49.10, R9: an entry read only lists every file it holds, the oldest first, each its role and its date, and a tap opens one as a file opens anywhere', (tester) async {
      final api = await openRejected(tester, change: false, moreFiles: [fileOf('attachment-shared', uploadedAt: '2026-11-15T10:00:00')]);

      expect(text(tester, AddEntryKeys.fileKey('attachment-1').title), 'en entries.fileInvoice · ${formatDate(DateTime(2026, 11, 5))}');
      expect(text(tester, AddEntryKeys.fileKey('attachment-shared').title), 'en entries.fileInvoice · ${formatDate(DateTime(2026, 11, 15))}');
      expect(tester.getTopLeft(find.byKey(AddEntryKeys.fileKey('attachment-1'))).dy, lessThan(tester.getTopLeft(find.byKey(AddEntryKeys.fileKey('attachment-shared'))).dy));

      await scrollAndTap(tester, api, AddEntryKeys.fileKey('attachment-shared'));

      expect(find.byKey(AttachmentScreen.pictureKey), findsOneWidget);
      expect(api.sentReads, contains('/projects/project-0/attachments/attachment-shared'));
    });

    testWidgets('redix-app #115 AC-49.10: an entry being changed lists no file, as Add entry shows its own file alone', (tester) async {
      await openRejected(tester, moreFiles: [fileOf('attachment-receipt', role: 'receipt'), fileOf('attachment-other', role: 'other')]);

      for (final file in ['attachment-1', 'attachment-receipt', 'attachment-other']) {
        expect(find.byKey(AddEntryKeys.fileKey(file)), findsNothing);
      }
    });

    testWidgets('redix-app #115 AC-49.10: each file read only is named by its own role', (tester) async {
      await openRejected(tester, change: false, moreFiles: [fileOf('attachment-receipt', role: 'receipt'), fileOf('attachment-other', role: 'other')]);

      expect([for (final file in ['attachment-1', 'attachment-receipt', 'attachment-other']) text(tester, AddEntryKeys.fileKey(file).title).split(' · ').first],
          ['en entries.fileInvoice', 'en entries.fileReceipt', 'en entries.fileOther']);
    });

    testWidgets('redix-api findings row 408: a kept PDF whose name says nothing of it is still a PDF, never drawn as a picture', (tester) async {
      await openRejected(tester, change: false, attachmentId: 'attachment-pdf-nameless');

      expect(tester.widget<Text>(find.byKey(AddEntryKeys.invoiceNameKey)).data, 'invoice');
      expect(find.byKey(AddEntryKeys.invoicePictureKey), findsNothing);
    });

    testWidgets('findings row 185: a kept PDF shows under the name it was kept with, its Arabic name too', (tester) async {
      await openRejected(tester, change: false, attachmentId: 'attachment-pdf');

      expect(tester.widget<Text>(find.byKey(AddEntryKeys.invoiceNameKey)).data, 'فاتورة.pdf');
    });

    testWidgets("findings rows 416, 418: an opened entry says when it was entered, under its date, on its project's clock", (tester) async {
      await openRejected(tester, change: false);

      expect(text(tester, AddEntryKeys.enteredAtKey), 'en entries.enteredAt: 06.11.2026 14:05');
    });

    testWidgets('the reason shows at the top, and the form holds what it held', (tester) async {
      await openRejected(tester);

      expect(tester.widget<Text>(find.byKey(AddEntryKeys.rejectionKey)).data, 'en entries.reason: الصورة غير واضحة');
      expect(typed(tester, AddEntryKeys.amountKey), '1150');
      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
      expect(find.byKey(AddEntryKeys.invoicePictureKey), findsOneWidget, reason: 'redix-app #90: the photo it was filled with stays after Edit');
      expect(find.byKey(AddEntryKeys.cameraKey), findsOneWidget);
    });

    testWidgets('saving goes to that entry, with its own id, file and figures', (tester) async {
      final api = await openRejected(tester);

      await tester.ensureVisible(find.byKey(AddEntryKeys.sendKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.sendKey)));

      expect(api.sentEntryPaths.single, 'PUT /projects/project-0/entries/entry-0');
      final body = api.sentEntries.single;
      expect((body['id'], body['attachmentId'], body['amount'], body['date'], body['submit']), ('entry-0', 'attachment-1', 1150, '2026-11-05', true));
      expect(body['supplierId'], isNotEmpty);
      expect(api.sentAttachments, isEmpty, reason: 'redix-app #90: the file it holds is not sent again');
      expect(body['tableId'], isNotEmpty);
    });

    testWidgets('R12, D10: a rejected contractor payment opens in its contract\'s table under the title تعديل, and goes back to its own entry', (tester) async {
      final api = await openEntries(tester, (api) {
        final item = api.addItem(api.addCategory('project-0', 'العظم'), 'بند الحديد');
        final contract = api.addContract('project-0', 'مقاول الحديد', value: 1000, itemId: item['id']! as String);
        final method = api.addPaymentMethod('project-0', 'شبكة');
        final account = api.addAccount('project-0', 'عهدتي', type: 'cashCustody', isMine: true);
        api
          ..addEntry(kind: 'contractorPayment', status: 'rejected', rejectionReason: 'المبلغ خطأ')
          ..entryDetails['entry-0'] = {
            'tableId': contract['id']!,
            'entry': {'id': 'entry-0', 'kind': 'contractorPayment', 'status': 'rejected', 'entryDate': '2026-11-05', 'amount': 500, 'movement': 'plus', 'accountId': account['id']!, 'description': 'دفعة', 'columnValues': '{}', 'paymentMethodId': method['id']!},
            'isOutsideContract': true,
            'attachments': const <Object>[],
          };
      });
      await openActions(tester, api, 'entry-0');
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.changeKey)));

      expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en entries.edit');
      expect(tester.widget<Text>(find.byKey(AddEntryKeys.tableKey.field.label)).data, 'مقاول الحديد (بند الحديد)');
      expect(find.byKey(AddEntryKeys.supplierKey), findsNothing);
      await tester.ensureVisible(find.byKey(AddEntryKeys.sendKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.sendKey)));

      expect(api.sentEntryPaths.single, 'PUT /projects/project-0/entries/entry-0');
      final body = api.sentEntries.single;
      expect((body['tableId'], body['isOutsideContract'], body['amount'], body['description']), (api.contracts['project-0']!.single['id'], true, 500, 'دفعة'));
    });
  });

  group('AC-50.2: «تعديل الوصف» changes an approved entry\'s description alone', () {
    Future<FakeApi> openApproved(WidgetTester tester) async {
      final api = await openEntries(tester, (api) {
        final item = api.addItem(api.addCategory('project-0', 'التشطيب'), 'بند اللياسة', tables: ['مواد']);
        final account = api.addAccount('project-0', 'عهدتي', type: 'cashCustody', isMine: true);
        api
          ..addEntry(status: 'approved', description: 'دفعة أولى')
          ..entryDetails['entry-0'] = {
            'tableId': FakeApi.firstTableOf(item),
            'entry': {'id': 'entry-0', 'kind': 'purchase', 'status': 'approved', 'entryDate': '2026-11-05', 'amount': 1150, 'movement': 'plus', 'accountId': account['id']!, 'description': 'دفعة أولى', 'columnValues': '{}'},
            'isOutsideContract': false,
            'attachments': <Object>[],
          };
      });
      await openActions(tester, api, 'entry-0');
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.describeKey)));
      return api;
    }

    String typed(WidgetTester tester, Key key) => tester.widget<TextField>(find.byKey(key)).controller!.text;

    testWidgets('AC-50.2, findings row 699: the dialog starts from the description the entry holds, sends what was typed, and the screen shows it trimmed once kept', (tester) async {
      final api = await openApproved(tester);
      expect(typed(tester, AddEntryKeys.describeKey.field), 'دفعة أولى');

      await tester.enterText(find.byKey(AddEntryKeys.describeKey.field), '  سقف الدور الأول  ');
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(api.sentDescriptions, [('entry-0', '  سقف الدور الأول  ')]);
      expect(find.byKey(ChangeDialog.dialogKey), findsNothing);
      expect(typed(tester, AddEntryKeys.descriptionKey), 'سقف الدور الأول');
    });

    testWidgets("AC-50.2, redix-api #107 R2: a description longer than the API's entryDescriptionMaxLength is refused in the dialog with its word, nothing is sent, and the screen keeps the old one", (tester) async {
      config.apply({'entryDescriptionMaxLength': '5'});
      addTearDown(() => config.apply({}));
      final api = await openApproved(tester);

      await tester.enterText(find.byKey(AddEntryKeys.describeKey.field), 'سقف الدور الأول');
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(text(tester, ChangeDialog.messageKey), 'en expenses.invalidDescription');
      expect(api.sentDescriptions, isEmpty);
      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
    });

    testWidgets("AC-50.2, redix-api findings row 725: a description the API refuses is told in the dialog with the entry form's word, never a bare key, and the screen keeps the old one", (tester) async {
      final api = await openApproved(tester);
      api.descriptionFailures['entry-0'] = 'invalidDescription';

      await tester.enterText(find.byKey(AddEntryKeys.describeKey.field), 'سقف الدور الأول');
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(text(tester, ChangeDialog.messageKey), 'en expenses.invalidDescription');
      expect(typed(tester, AddEntryKeys.descriptionKey), 'دفعة أولى');
    });
  });

  group('a saved payment is counted once in its contract\'s figures', () {
    /// The entries of a contract of 1,000 holding [paid] and [pending], with one saved payment of [amount], opened to read.
    Future<FakeApi> openSaved(WidgetTester tester, {required String status, double amount = 500, double paid = 0, double pending = 0, bool isOutside = false}) async {
      final api = await openEntries(tester, (api) {
        final item = api.addItem(api.addCategory('project-0', 'العظم'), 'بند الحديد');
        final contract = api.addContract('project-0', 'مقاول الحديد', value: 1000, paid: paid, pending: pending, itemId: item['id']! as String);
        final account = api.addAccount('project-0', 'عهدتي', type: 'cashCustody', isMine: true);
        api
          ..addEntry(kind: 'contractorPayment', status: status, amount: amount)
          ..entryDetails['entry-0'] = {
            'tableId': contract['id']!,
            'entry': {'id': 'entry-0', 'kind': 'contractorPayment', 'status': status, 'entryDate': '2026-11-05', 'amount': amount, 'movement': amount < 0 ? 'minus' : 'plus', 'accountId': account['id']!, 'description': 'دفعة', 'columnValues': '{}'},
            'isOutsideContract': isOutside,
            'attachments': const <Object>[],
          };
      }, permissions: managerAndFinance);
      await openActions(tester, api, 'entry-0');
      return api;
    }

    String remaining(WidgetTester tester) => tester.widget<Text>(find.byKey(AddEntryKeys.remainingKey)).data!;

    testWidgets('a waiting payment, already in what waits, is not added again', (tester) async {
      await openSaved(tester, status: 'pendingApproval', pending: 500);

      expect(remaining(tester), '500.00');
      expect(find.byKey(AddEntryKeys.overrunKey), findsNothing);
    });

    testWidgets('an approved payment, already in what was paid, is not added again and raises no false overrun', (tester) async {
      await openSaved(tester, status: 'approved', amount: 800, paid: 800);

      expect(remaining(tester), '200.00');
      expect(find.byKey(AddEntryKeys.overrunKey), findsNothing);
    });

    testWidgets('a deduction, already counted, is not added again', (tester) async {
      await openSaved(tester, status: 'approved', amount: -100, paid: 400);

      expect(remaining(tester), '600.00');
    });

    testWidgets('a draft is in neither sum, so its amount is counted', (tester) async {
      await openSaved(tester, status: 'draft', paid: 200);

      expect(remaining(tester), '300.00');
    });

    testWidgets('a rejected payment is in neither sum, so its amount is counted', (tester) async {
      await openSaved(tester, status: 'rejected', paid: 200);

      expect(remaining(tester), '300.00');
    });

    testWidgets('a payment saved outside the contract was never in its figures', (tester) async {
      await openSaved(tester, status: 'pendingApproval', paid: 200, isOutside: true);

      expect(remaining(tester), '800.00');
    });

    testWidgets('changing a waiting amount counts only the change', (tester) async {
      final api = await openSaved(tester, status: 'pendingApproval', pending: 500);
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.changeKey)));
      expect(find.byKey(AddEntryKeys.sendKey), findsOneWidget);

      await tester.ensureVisible(find.byKey(AddEntryKeys.amountKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddEntryKeys.amountKey), '700');
      await tester.pumpAndSettle();

      expect(remaining(tester), '300.00');
    });

    /// Changes the saved payment's amount to [typed] in the form [api]'s entry opened.
    Future<void> changeAmount(WidgetTester tester, FakeApi api, String typed) async {
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.changeKey)));
      await tester.ensureVisible(find.byKey(AddEntryKeys.amountKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddEntryKeys.amountKey), typed);
      await tester.pumpAndSettle();
    }

    testWidgets('redix-api #232 R3: a change that brings what remains to exactly zero is no overrun, though its doubles differ in the last digit', (tester) async {
      final api = await openSaved(tester, status: 'pendingApproval', paid: 64.18, pending: 500);

      await changeAmount(tester, api, '935.82');

      expect(find.byKey(AddEntryKeys.overrunKey), findsNothing);
    });

    testWidgets('redix-api #232 R3: a change of one halala beyond what remains is an overrun', (tester) async {
      final api = await openSaved(tester, status: 'pendingApproval', paid: 64.18, pending: 500);

      await changeAmount(tester, api, '935.83');

      expect(remaining(tester), '(0.01)');
      expect(find.byKey(AddEntryKeys.overrunKey), findsOneWidget);
    });

    testWidgets('moving a waiting payment outside the contract takes it out of what remains', (tester) async {
      final api = await openSaved(tester, status: 'pendingApproval', pending: 500);
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.changeKey)));
      expect(find.byKey(AddEntryKeys.sendKey), findsOneWidget);

      await tester.ensureVisible(find.byKey(AddEntryKeys.outsideKey));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(AddEntryKeys.outsideKey)));

      expect(remaining(tester), '1,000.00');
    });
  });

  testWidgets('R5: one إضافة قيد button sits at the bottom of the home, and opens the screen to add an entry', (tester) async {
    final api = await openHome(tester, (api) {});

    expect(text(tester, HomeScreen.addEntryKey('project-0').label), 'en entries.new');
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.addEntryKey('project-0'))));

    expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en entries.new');
  });

  group('search', () {
    /// القيود opened from the home's search button, over entries of two kinds, two people and several days, showing everyone's.
    Future<FakeApi> openSearch(WidgetTester tester) async {
      final api = await openHome(tester, (api) {
        api
          ..addEntry(status: 'approved')
          ..addEntry(kind: 'contractorPayment', status: 'approved', amount: 12000)
          ..addEntry(isMine: false, status: 'rejected', amount: 300)
          ..addEntry(kind: 'contractorPayment', isMine: false);
        api.entryRows.firstWhere((row) => row['id'] == 'entry-3')
          ..['supplierName'] = 'مؤسسة أحمد للمقاولات'
          ..['entryDate'] = '2026-10-20';
        api.entryRows.firstWhere((row) => row['id'] == 'entry-1')['tableName'] = 'بند الحديد';
      });
      await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
      return api;
    }

    List<String> shownRows(WidgetTester tester) => idsKeyedBy(EntriesScreen.rowKey);

    Future<void> choose(WidgetTester tester, FakeApi api, Key chip, Key item) async {
      await openFilters(tester, api);
      await tester.ensureVisible(find.byKey(chip));
      await tester.pumpAndSettle();
      await act(tester, api, () => tester.tap(find.byKey(chip)));
      await act(tester, api, () => tester.tap(find.byKey(item)));
      await act(tester, api, () => tester.tap(find.byKey(chip)));
    }

    testWidgets('findings row 210: a word typed letter by letter asks the API once, when typing pauses, for the whole word', (tester) async {
      final api = await openSearch(tester);
      final field = find.byKey(SearchLine.searchKey);
      final readsBefore = api.entryQueries.length;

      await act(tester, api, () async {
        for (final typed in ['ا', 'اح', 'احم', 'احمد']) {
          await tester.enterText(field, typed);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(api.entryQueries, hasLength(readsBefore));
        await tester.pump(SearchLine.apiPause);
      });

      expect(api.entryQueries, hasLength(readsBefore + 1));
      expect(api.entryQueries.last['text'], ['احمد']);
      expect(shownRows(tester), ['entry-3']);
    });

    testWidgets('findings row 210: the ✕ closes the line before typing pauses, and what was typed is never asked', (tester) async {
      final api = await openSearch(tester);
      final field = find.byKey(SearchLine.searchKey);

      await act(tester, api, () async {
        await tester.enterText(field, 'احمد');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(SearchLine.closeKey));
        await tester.pump(SearchLine.apiPause);
      });

      expect(api.entryQueries.where((query) => query['text']?.contains('احمد') ?? false), isEmpty);
      expect(shownRows(tester), hasLength(4));
    });

    testWidgets('R4: the search beside القيود opens the list ready to type, and the API is asked for one page, not every entry', (tester) async {
      final api = await openSearch(tester);

      expect(tester.widget<SearchBar>(find.byKey(SearchLine.searchKey)).autoFocus, isTrue);
      expect(shownRows(tester), ['entry-3', 'entry-2', 'entry-1', 'entry-0']);
      expect(api.entryReads.last, greaterThan(0));
    });

    testWidgets('R8, R16, redix-app #104: the API is asked the text, and finds the item, the supplier and the amount, Arabic spelling read as one and digits in either script', (tester) async {
      final api = await openSearch(tester);

      await searchFor(tester, api, 'احمد');
      expect(shownRows(tester), ['entry-3']);
      await searchFor(tester, api, 'الحديد');
      expect(shownRows(tester), ['entry-1']);
      await searchFor(tester, api, '١٢٠٠٠');
      expect(shownRows(tester), ['entry-1']);
      expect(api.entryQueries.last['text'], ['12000']);
    });

    testWidgets('R8, redix-app #104: a kind and a status from their lists keep only what holds both, mine keeps only mine, and clearing shows all again', (tester) async {
      final api = await openSearch(tester);

      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('contractorPayment'));
      await choose(tester, api, EntriesScreen.statusChoiceKey, EntriesScreen.statusFilterKey('entries.approved'));
      expect(shownRows(tester), ['entry-1']);
      expect(api.entryQueries.last['kinds'], ['contractorPayment']);
      expect(api.entryQueries.last['statuses'], ['approved']);

      await scrollAndTap(tester, api, EntriesScreen.clearKey);
      expect(shownRows(tester), ['entry-3', 'entry-2', 'entry-1', 'entry-0']);
      expect(find.byKey(EntriesScreen.clearKey), findsNothing);

      await scrollAndTap(tester, api, EntriesScreen.mineKey);
      expect(shownRows(tester), ['entry-1', 'entry-0']);
      expect(api.entryQueries.last['mine'], ['true']);
    });

    testWidgets('redix-api findings row 337: the filters end with how many the search keeps of those the user sees, counted beside each search', (tester) async {
      final api = await openSearch(tester);
      await openFilters(tester, api);
      expect(text(tester, EntriesScreen.countKey), 'en entries.countOf 4 4');

      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('contractorPayment'));
      await choose(tester, api, EntriesScreen.statusChoiceKey, EntriesScreen.statusFilterKey('entries.approved'));
      expect(text(tester, EntriesScreen.countKey), 'en entries.countOf 1 4');
    });

    testWidgets('redix-app #104, D4: a search does not outlive the Entries screen; opened again, nothing is typed or chosen', (tester) async {
      final api = await openSearch(tester);
      await searchFor(tester, api, 'احمد');
      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('purchase'));

      await act(tester, api, () => tester.pageBack());
      await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));

      expect(api.entryQueries.last, {'take': ['5']});
      expect(find.descendant(of: find.byKey(SearchLine.searchKey), matching: find.text('احمد')), findsNothing);
      expect(tester.widget<Icon>(find.byKey(SearchIcons.filtersKey.icon)).icon, Icons.filter_alt_outlined);
    });

    testWidgets('R8, redix-app #104: a period chosen under the arrow is asked of the API as its first and last day, both kept', (tester) async {
      final api = await openSearch(tester);

      await openFilters(tester, api);
      await scrollAndTap(tester, api, EntriesScreen.periodKey);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(of: find.byType(DateRangePickerDialog), matching: find.byType(TextField));
      await tester.enterText(fields.first, '10/20/2026');
      await tester.enterText(fields.last, '11/04/2026');
      await act(tester, api, () => tester.tap(find.text(MaterialLocalizations.of(tester.element(fields.first)).okButtonLabel)));

      expect(api.entryQueries.last['from'], ['2026-10-20']);
      expect(api.entryQueries.last['to'], ['2026-11-04']);
      expect(shownRows(tester), ['entry-3']);
    });

    /// Opens the «رقم القيد» filter and saves [typed] in its dialog.
    Future<void> askNumber(WidgetTester tester, FakeApi api, String typed) async {
      await scrollAndTap(tester, api, EntriesScreen.numberKey);
      await tester.enterText(find.byKey(OneFieldDialog.fieldKey), typed);
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));
    }

    testWidgets('redix-api #128, AC-54.5, D4: the «رقم القيد» chip asks for the number on a number keyboard, keeps that entry alone, says it, and clearing shows all again', (tester) async {
      final api = await openSearch(tester);
      await openFilters(tester, api);
      await scrollAndTap(tester, api, EntriesScreen.numberKey);

      expect(tester.widget<TextField>(find.byKey(OneFieldDialog.fieldKey)).keyboardType, TextInputType.number);
      await tester.enterText(find.byKey(OneFieldDialog.fieldKey), '٣');
      await act(tester, api, () => tester.tap(find.byKey(ChangeDialog.saveKey)));

      expect(api.entryQueries.last['number'], ['3']);
      expect(shownRows(tester), ['entry-2']);
      expect(text(tester, EntriesScreen.numberKey.label), 'en entries.numberFilterSet 3');
      expect(text(tester, EntriesScreen.detailsKey('entry-2')), startsWith('en entries.numberOf 3 · '));

      await scrollAndTap(tester, api, EntriesScreen.clearKey);
      expect(api.entryQueries.last.containsKey('number'), isFalse);
      expect(shownRows(tester), ['entry-3', 'entry-2', 'entry-1', 'entry-0']);
      expect(text(tester, EntriesScreen.numberKey.label), 'en entries.number');
    });

    testWidgets('redix-api #128, AC-54.5: the number narrows with every other filter, and one no entry has, or one with another filter it fails, lists nothing', (tester) async {
      final api = await openSearch(tester);
      await openFilters(tester, api);

      await askNumber(tester, api, '2');
      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('contractorPayment'));
      expect(shownRows(tester), ['entry-1']);
      expect(api.entryQueries.last['kinds'], ['contractorPayment']);

      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('contractorPayment'));
      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('purchase'));
      expect(shownRows(tester), isEmpty);

      await askNumber(tester, api, '99');
      expect(api.entryQueries.last['number'], ['99']);
      expect(find.byKey(ApiListBody.emptyKey), findsOneWidget);
    });

    testWidgets('redix-api #128, D4: a number saved empty keeps every number again', (tester) async {
      final api = await openSearch(tester);
      await openFilters(tester, api);
      await askNumber(tester, api, '2');

      await askNumber(tester, api, '');

      expect(api.entryQueries.last.containsKey('number'), isFalse);
      expect(shownRows(tester), ['entry-3', 'entry-2', 'entry-1', 'entry-0']);
      expect(text(tester, EntriesScreen.numberKey.label), 'en entries.number');
    });

    testWidgets('redix-app #104: clearing the filters keeps what was typed, which the search line still shows', (tester) async {
      final api = await openSearch(tester);

      await searchFor(tester, api, 'احمد');
      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('purchase'));
      expect(shownRows(tester), isEmpty);
      await scrollAndTap(tester, api, EntriesScreen.clearKey);

      expect(api.entryQueries.last['text'], ['احمد']);
      expect(api.entryQueries.last.containsKey('kinds'), isFalse);
      expect(shownRows(tester), ['entry-3']);
      expect(find.descendant(of: find.byKey(SearchLine.searchKey), matching: find.text('احمد')), findsOneWidget);
    });

    testWidgets('redix-app #104: the entries come a page at a time, as many as chosen in Settings, and Show more reads as many again', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: field, units: ['الفلة الغربية']);
      for (var entry = 0; entry < 7; entry++) {
        api.addEntry();
      }
      await pumpRedix(tester, api, stored: {'session': keptSession}, preferences: {'entriesShown_count': 5});
      await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
      await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));

      expect(shownRows(tester), hasLength(5));
      await tester.dragUntilVisible(find.byKey(EntriesScreen.moreKey), listRows, const Offset(0, -200));
      await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.moreKey)));
      await tester.dragUntilVisible(find.byKey(EntriesScreen.rowKey('entry-0')), listRows, const Offset(0, -200));

      expect(find.byKey(EntriesScreen.moreKey), findsNothing);
      expect(api.entryReads.last, 5);
      expect(api.entryQueries.last['before'], ['entry-2']);
    });

    testWidgets('redix-app #104: Show more asks for as many again with what was typed and chosen still asked', (tester) async {
      final api = FakeApi()..addProject('مشروع A', permissions: field, units: ['الفلة الغربية']);
      for (var entry = 0; entry < 7; entry++) {
        api.addEntry();
      }
      await pumpRedix(tester, api, stored: {'session': keptSession}, preferences: {'entriesShown_count': 5});
      await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));
      await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));
      await openFilters(tester, api);
      await choose(tester, api, EntriesScreen.kindChoiceKey, EntriesScreen.kindKey('purchase'));
      await foldFilters(tester, api);

      await tester.dragUntilVisible(find.byKey(EntriesScreen.moreKey), listRows, const Offset(0, -200));
      await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.moreKey)));

      expect(api.entryReads.last, 5);
      expect(api.entryQueries.last['kinds'], ['purchase']);
      expect(api.entryQueries.last.containsKey('mine'), isFalse);
    });
  });

  testWidgets('redix-api #128, AC-54.4, D5: on the home, every card\'s details line starts with its «رقم القيد», whoever entered it', (tester) async {
    await openHome(tester, (api) {
      api
        ..addEntry(number: 312)
        ..addEntry(number: 318, isMine: false, kind: 'revenue', status: 'approved');
    });

    expect(text(tester, EntriesScreen.detailsKey('entry-0')), startsWith('en entries.numberOf 312 · شركة A'));
    expect(text(tester, EntriesScreen.detailsKey('entry-1')), startsWith('en entries.numberOf 318 · '));
  });

  testWidgets('redix-api #128, AC-54.4: an entry opened is titled by its «رقم القيد»', (tester) async {
    final api = await openHome(tester, (api) => api.addEntry(number: 312, status: 'approved'));

    await openActions(tester, api, 'entry-0');

    expect(text(tester, ScreenTitle.titleKey), 'en entries.numberOf 312');
  });

  testWidgets('redix-api #128, AC-54.7: an entry waiting on the phone shows no «رقم القيد», and shows the one the API gave once it is kept there', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A', permissions: field, units: ['الفلة الغربية'])
      ..entryAnswer = (status: 503, body: const {});
    final store = MemoryStore();
    await store.write('outbox', 'entry-9', '{"ownerId":"user-signed-in","projectId":"project-0","route":"entries","body":{"id":"entry-9","amount":9,"date":"2026-11-05"},"fileName":"","refusal":"","title":"بند اللياسة","details":"شركة A"}');
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

    expect(text(tester, WaitingScreen.detailsKey('entry-9')), isNot(contains('entries.numberOf')));

    api
      ..entryAnswer = (status: 201, body: const {})
      ..addEntry(id: 'entry-9', number: 57);
    await act(tester, api, () => tester.pump(Outbox.tryEvery));
    await act(tester, api, () => tester.pageBack());
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.searchEntriesKey('project-0'))));

    expect(api.sentEntryPaths, contains('/projects/project-0/entries'));
    expect(text(tester, EntriesScreen.detailsKey('entry-9')), startsWith('en entries.numberOf 57 · '));
  });

  testWidgets('AC-16.2: an offline change that arrives after approval says it was not applied', (tester) async {
    final api = FakeApi()
      ..addProject('مشروع A', permissions: field, units: ['الفلة الغربية'])
      ..entryAnswer = (status: 409, body: const {'code': 'entryApproved'});
    final store = MemoryStore();
    await store.write('outbox', 'entry-0', '{"ownerId":"user-signed-in","projectId":"project-0","route":"entries/entry-0","body":{"id":"entry-0","amount":9},"fileName":"","refusal":"","title":"","details":""}');
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.pump(const Duration(seconds: 20)));
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

    expect(text(tester, WaitingScreen.stateKey('entry-0')), 'en expenses.entryApproved');
  });
}

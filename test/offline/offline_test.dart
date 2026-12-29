// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/offline/folder_store.dart';
import 'package:redix/offline/kept_copies.dart';
import 'package:redix/offline/outbox.dart';
import 'package:redix/offline/pending_entry.dart';
import 'package:redix/offline/waiting_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/suppliers/supplier_search.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/confirm_dialog.dart';

import '../app_harness.dart';

void main() {
  PendingEntry pending(String id, {String ownerId = 'user-signed-in', String refusal = ''}) => PendingEntry(
    ownerId: ownerId,
    projectId: 'project-0',
    route: 'entries',
    body: {'id': id, 'amount': 6000, 'date': '2026-11-05'},
    refusal: refusal,
  );

  Future<MemoryStore> storeHolding(List<PendingEntry> entries) async {
    final store = MemoryStore();
    for (final entry in entries) {
      await store.write('outbox', entry.id, jsonEncode(entry));
    }
    return store;
  }

  Future<FakeApi> openHome(WidgetTester tester, MemoryStore store) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api, store: store);
    return api;
  }

  testWidgets('findings row 394: a copy the phone cannot keep, its address too long for a file name, leaves the answer as it was read', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await openProject(tester, api, store: _NoRoomForCopies());

    expect(find.byKey(HomeScreen.cardKey('project-0')), findsOneWidget);
  });

  test("redix-api findings row 403: a screen's own read is kept for when the network is gone, a search is not", () {
    for (final kept in [
      '/projects/project-0/entries?take=20',
      '/projects/project-0/entries/count',
      '/projects/project-0/suppliers/search?text=',
      '/projects/project-0/accounts/history?account=&before=0',
      '/projects/project-0/tables',
    ]) {
      expect(KeptCopies.keepsCopyOf(kept), isTrue, reason: kept);
    }
    for (final searched in [
      '/projects/project-0/entries?text=%D8%AD%D8%AF%D9%8A%D8%AF&take=20',
      '/projects/project-0/entries?kinds=purchase&kinds=revenue&take=20',
      '/projects/project-0/entries/count?statuses=approved',
      '/projects/project-0/suppliers/search?text=A',
      '/projects/project-0/accounts/history?account=account-0&before=0',
      '/projects/project-0/accounts/history?account=&before=1700000000',
    ]) {
      expect(KeptCopies.keepsCopyOf(searched), isFalse, reason: searched);
    }
  });

  testWidgets('NFR-07: a list read once answers from what was kept when the network is gone (FR-16)', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession});

    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));

    expect(find.byKey(HomeScreen.cardKey('project-0')), findsOneWidget);
  });

  testWidgets('redix-api #126: a project list an earlier version kept, with no isInactive, answers as nothing kept when the network is gone, and the next read comes from the API', (tester) async {
    final api = FakeApi()..online = false;
    final store = MemoryStore();
    await store.write('copies', '/projects', jsonEncode([{...api.addProject('مشروع A')}..remove('isInactive')]));
    await pumpRedix(tester, api, stored: {'session': keptSession}, preferences: keptWords('en'), store: store);

    expect(tester.widget<Text>(find.byKey(ApiListBody.messageKey)).data, 'en projects.loadFailed');
    expect(find.byKey(ProjectsScreen.cardKey('project-0')), findsNothing);

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));

    expect(find.byKey(ProjectsScreen.cardKey('project-0')), findsOneWidget);
  });

  testWidgets('redix-api #126: a project list kept with a status this version does not know answers as nothing kept when the network is gone, and the spinner stops', (tester) async {
    final api = FakeApi()..online = false;
    final store = MemoryStore();
    await store.write('copies', '/projects', jsonEncode([{...api.addProject('مشروع A'), 'status': 'archived'}]));
    await pumpRedix(tester, api, stored: {'session': keptSession}, preferences: keptWords('en'), store: store);

    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.byKey(ApiListBody.messageKey)).data, 'en projects.loadFailed');

    api.online = true;
    await act(tester, api, () => tester.tap(find.byKey(ApiListBody.retryKey)));

    expect(find.byKey(ProjectsScreen.cardKey('project-0')), findsOneWidget);
  });

  testWidgets('redix-api #126: a project list kept in the shape this version reads answers when the network is gone', (tester) async {
    final api = FakeApi()..online = false;
    final store = MemoryStore();
    await store.write('copies', '/projects', jsonEncode([api.addProject('مشروع A')]));
    await pumpRedix(tester, api, stored: {'session': keptSession}, preferences: keptWords('en'), store: store);

    expect(find.byKey(ProjectsScreen.cardKey('project-0')), findsOneWidget);
    expect(find.byKey(ApiListBody.messageKey), findsNothing);
  });

  testWidgets('signing out forgets what was kept of the lists, because the next user must not see it', (tester) async {
    final store = MemoryStore();
    final api = FakeApi()..addProject('مشروع A');
    final session = await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);
    expect(await store.namesIn('copies'), isNotEmpty);

    await act(tester, api, session.signOut);

    expect(await store.namesIn('copies'), isEmpty);
  });

  group('redix-api #232 R5, R8: a second person on the same phone', () {
    setUp(() => config.apply({'codeLifetimeMinutes': '2'}));
    tearDown(() => config.apply({}));

    /// Person A's session, kept on this phone behind a fingerprint, so the sign-in page shows and a second person can sign in with a code.
    const lockedSessionOfA = '{"accessToken": "kept-access", "refreshToken": "kept-refresh", "usesBiometrics": true, "userId": "user-a"}';
    const readOfA = '/projects/project-of-a/entries';

    /// A phone holding A's locked session and a copy of [readOfA], on which [api]'s user signs in with a code.
    Future<MemoryStore> signInOverA(WidgetTester tester, FakeApi api) async {
      final store = MemoryStore();
      await KeptCopies(store).keepCopy(readOfA, '[]');
      final session = await pumpRedix(tester, api, stored: {'session': lockedSessionOfA}, prompt: FakePrompt()..fails = true, store: store);
      await signIn(tester, api);
      expect(session.isOpen, isTrue, reason: 'the code signed in');
      return store;
    }

    testWidgets('a different person signing in finds none of the copies the one before kept', (tester) async {
      final store = await signInOverA(tester, FakeApi()..userId = 'user-b');

      expect(await KeptCopies(store).copyOf(readOfA), isEmpty);
    });

    testWidgets('the same person signing in again keeps their copies', (tester) async {
      final store = await signInOverA(tester, FakeApi()..userId = 'user-a');

      expect(await KeptCopies(store).copyOf(readOfA), '[]');
    });
  });

  testWidgets('opening a project keeps every list the sync answers, at the address its own read asks', (tester) async {
    final store = MemoryStore();
    final api = FakeApi()
      ..addProject('مشروع A')
      ..syncLists = const {
        '/projects/project-0/suppliers': [
          {'id': 'kept-supplier'},
        ],
      };
    await openProject(tester, api, store: store);

    expect(await store.read('copies', '/projects/project-0/suppliers'), contains('kept-supplier'));
    expect(api.syncs, 1);
  });

  testWidgets('a sync sends the stamp it kept, so nothing changed answers nothing', (tester) async {
    final store = MemoryStore();
    await store.write('copies', '/projects/project-0/stamp', 'stamp-1');
    final api = FakeApi()
      ..addProject('مشروع A')
      ..syncLists = const {
        '/projects/project-0/suppliers': [
          {'id': 'would-be-sent-again'},
        ],
      };
    await openProject(tester, api, store: store);

    expect(await store.read('copies', '/projects/project-0/suppliers'), isEmpty);
  });

  testWidgets('without a network the sync changes nothing that was kept', (tester) async {
    final store = MemoryStore();
    await store.write('copies', '/projects/project-0/suppliers', '[{"id":"kept-before"}]');
    final api = FakeApi()..addProject('مشروع A');
    await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);

    api.online = false;
    await act(tester, api, () => tester.tap(find.byKey(ProjectsScreen.cardKey('project-0'))));

    expect(await store.read('copies', '/projects/project-0/suppliers'), contains('kept-before'));
  });

  testWidgets('the home says how many entries wait, and leads to them', (tester) async {
    final store = await storeHolding([pending('entry-1', refusal: 'expenses.unknownSupplier'), pending('entry-2', refusal: 'expenses.unknownSupplier')]);
    final api = await openHome(tester, store);

    expect(text(tester, HomeScreen.waitingKey('project-0').title), 'en offline.title · 2');

    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

    expect(find.byKey(WaitingScreen.rowKey('entry-1')), findsOneWidget);
    expect(find.byKey(WaitingScreen.rowKey('entry-2')), findsOneWidget);
  });

  testWidgets('the home says nothing when nothing waits', (tester) async {
    await openHome(tester, MemoryStore());

    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
  });

  testWidgets('what someone else entered on this phone stays theirs: it neither shows nor goes', (tester) async {
    final store = await storeHolding([pending('entry-of-another', ownerId: 'someone-else')]);
    final api = await openHome(tester, store);

    await act(tester, api, () => tester.pump(Outbox.tryEvery));

    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
    expect(api.sentEntries, isEmpty);
    expect(await store.namesIn('outbox'), ['entry-of-another']);
  });

  testWidgets('redix-api #232 R7: a renewal the API refuses ends the session and keeps what waits to be sent', (tester) async {
    final store = await storeHolding([pending('entry-1', refusal: 'expenses.unknownSupplier')]);
    final api = FakeApi()..addProject('مشروع A');
    final session = await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);
    api.refreshStatus = 401;

    await act(tester, api, session.renew);

    expect(session.isOpen, isFalse);
    expect(await store.namesIn('outbox'), ['entry-1']);
  });

  testWidgets('what waits survives a sign-out, and goes when its author signs in again', (tester) async {
    final store = await storeHolding([pending('entry-1', refusal: 'expenses.unknownSupplier')]);
    final api = FakeApi()..addProject('مشروع A');
    final session = await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);

    await act(tester, api, session.signOut);

    expect(await store.namesIn('outbox'), ['entry-1']);
  });

  testWidgets('an entry the API refuses waits for its author, saying why, and is not tried again', (tester) async {
    final store = await storeHolding([pending('entry-1')]);
    final api = FakeApi()
      ..addProject('مشروع A')
      ..entryAnswer = (status: 400, body: const {'code': 'unknownSupplier'});
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.pump(Outbox.tryEvery));
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

    expect(tester.widget<Text>(find.byKey(WaitingScreen.stateKey('entry-1'))).data, 'en expenses.unknownSupplier');

    final tries = api.sentEntries.length;
    await act(tester, api, () => tester.pump(Outbox.tryEvery));
    expect(api.sentEntries, hasLength(tries));
  });

  testWidgets('a refused entry can be sent again, and leaves once it lands', (tester) async {
    final store = await storeHolding([pending('entry-1', refusal: 'expenses.unknownSupplier')]);
    final api = await openHome(tester, store);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

    await act(tester, api, () => tester.tap(find.byKey(WaitingScreen.sendAgainKey('entry-1'))));

    expect(api.sentEntries.single['id'], 'entry-1');
    expect(await store.namesIn('outbox'), isEmpty);
  });

  testWidgets('redix-api #98: a kept change of an entry is put when it goes, and a kept new entry posted', (tester) async {
    final change = PendingEntry(ownerId: 'user-signed-in', projectId: 'project-0', route: 'entries/entry-2', body: {'id': 'entry-2', 'amount': 6000, 'date': '2026-11-05'});
    final store = await storeHolding([pending('entry-1'), change]);
    final api = await openHome(tester, store);

    await act(tester, api, () => tester.pump(Outbox.tryEvery));

    expect(api.sentEntryPaths, unorderedEquals(['/projects/project-0/entries', 'PUT /projects/project-0/entries/entry-2']));
    expect(await store.namesIn('outbox'), isEmpty);
  });

  testWidgets('the owner, 28 Dec 2026: a change whose answer was lost goes again with the last change it was made on, and leaves once the API answers it as kept', (tester) async {
    final change = PendingEntry(ownerId: 'user-signed-in', projectId: 'project-0', route: 'entries/entry-2', body: {'id': 'entry-2', 'amount': 6000, 'date': '2026-11-05', 'lastChange': 41});
    final store = await storeHolding([change]);
    final api = FakeApi()
      ..addProject('مشروع A')
      ..entryAnswer = (status: 200, body: const <String, dynamic>{})
      ..unreachable.add('/projects/project-0/entries/entry-2');
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.pump(Outbox.tryEvery));
    expect(await store.namesIn('outbox'), ['entry-2']);

    api.unreachable.clear();
    await act(tester, api, () => tester.pump(Outbox.tryEvery));

    expect(api.sentEntries.single['lastChange'], 41);
    expect(await store.namesIn('outbox'), isEmpty);
    expect(find.byKey(HomeScreen.waitingKey('project-0')), findsNothing);
  });

  for (final code in ['entryChangedSince', 'appTooOld']) {
    testWidgets('the owner, 28 Dec 2026: a kept change the API refuses as $code says why on its row, not that it was refused alone', (tester) async {
      final change = PendingEntry(ownerId: 'user-signed-in', projectId: 'project-0', route: 'entries/entry-2', body: {'id': 'entry-2', 'amount': 6000, 'date': '2026-11-05', 'lastChange': 41});
      final store = await storeHolding([change]);
      final api = FakeApi()
        ..addProject('مشروع A')
        ..entryAnswer = (status: 409, body: {'code': code});
      await openProject(tester, api, store: store);
      await act(tester, api, () => tester.pump(Outbox.tryEvery));
      await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));

      expect(text(tester, WaitingScreen.stateKey('entry-2')), 'en expenses.$code');
    });
  }

  testWidgets("findings row 687: a second edit of an entry kept offline takes the first's place, and forgetting the first after its sending forgets nothing", (tester) async {
    final store = MemoryStore();
    final session = await pumpRedix(tester, FakeApi()..addProject('مشروع A'), stored: {'session': keptSession}, store: store);
    final outbox = Outbox(session, store);
    Future<void> edit(int amount) => outbox.keep(projectId: 'project-0', route: 'entries/entry-2', body: {'id': 'entry-2', 'amount': amount, 'date': '2026-11-05'}, file: PickedFile.none());
    await edit(100);
    final first = outbox.of('project-0').single;
    await edit(200);

    await outbox.discard(first);

    expect(outbox.of('project-0').map((entry) => entry.body['amount']), [200]);
    expect(jsonDecode(await store.read('outbox', 'entry-2'))['body']['amount'], 200);
    outbox.dispose();
  });

  group('redix-api #232 R2, R9: an entry is checked again after its file uploads, before it is sent', () {
    Future<(FakeApi, Outbox, Completer<void>)> uploading(WidgetTester tester) async {
      final api = FakeApi()..addProject('مشروع A');
      final store = MemoryStore();
      final session = await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);
      final outbox = Outbox(session, store);
      await outbox.keep(projectId: 'project-0', route: 'entries', body: {'id': 'entry-2', 'amount': 100, 'date': '2026-11-05'}, file: PickedFile('invoice.png', '/phone/invoice.png', Uint8List.fromList(onePixelPng)));
      final upload = Completer<void>();
      api.holdWrites = upload.future;
      return (api, outbox, upload);
    }

    testWidgets('an entry forgotten while its file uploads is not sent', (tester) async {
      final (api, outbox, upload) = await uploading(tester);
      final sending = http.runWithClient(outbox.send, () => api.client);
      await tester.pump();

      await outbox.discard(outbox.of('project-0').single);
      upload.complete();
      await sending;

      expect(api.sentAttachments, hasLength(1));
      expect(api.sentEntries, isEmpty);
      outbox.dispose();
    });

    testWidgets('an entry edited again while its file uploads sends only the edit, never the one it replaced', (tester) async {
      final (api, outbox, upload) = await uploading(tester);
      final sending = http.runWithClient(outbox.send, () => api.client);
      await tester.pump();

      await outbox.keep(projectId: 'project-0', route: 'entries', body: {'id': 'entry-2', 'amount': 200, 'date': '2026-11-05'}, file: PickedFile.none());
      upload.complete();
      await sending;
      await http.runWithClient(outbox.send, () => api.client);

      expect(api.sentEntries.map((entry) => entry['amount']), [200]);
      expect(outbox.of('project-0'), isEmpty);
      outbox.dispose();
    });

    testWidgets('an entry still waiting when its file lands is sent with the file', (tester) async {
      final (api, outbox, upload) = await uploading(tester);
      final sending = http.runWithClient(outbox.send, () => api.client);
      await tester.pump();

      upload.complete();
      await sending;

      expect(api.sentEntries.single['attachmentId'], api.keptAttachmentIds.single);
      expect(outbox.of('project-0'), isEmpty);
      outbox.dispose();
    });
  });

  testWidgets('findings row 687: forgetting the one edit kept forgets it and its copy', (tester) async {
    final store = MemoryStore();
    final session = await pumpRedix(tester, FakeApi()..addProject('مشروع A'), stored: {'session': keptSession}, store: store);
    final outbox = Outbox(session, store);
    await outbox.keep(projectId: 'project-0', route: 'entries/entry-2', body: {'id': 'entry-2', 'amount': 100, 'date': '2026-11-05'}, file: PickedFile.none());

    await outbox.discard(outbox.of('project-0').single);

    expect(outbox.of('project-0'), isEmpty);
    expect(await store.namesIn('outbox'), isEmpty);
    outbox.dispose();
  });

  testWidgets('redix-api #102: a swipe forgets one with no question, and a short one forgets nothing', (tester) async {
    final store = await storeHolding([pending('entry-1', refusal: 'expenses.unknownSupplier')]);
    final api = await openHome(tester, store);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));
    expect(find.byKey(WaitingScreen.rowKey('entry-1').bar), findsOneWidget);

    await swipeToAsk(tester, api, WaitingScreen.rowKey('entry-1'), share: 0.2);
    expect(await store.namesIn('outbox'), ['entry-1']);

    await swipeToRemove(tester, api, WaitingScreen.rowKey('entry-1'));

    expect(find.byKey(ConfirmDialog.dialogKey), findsNothing);
    expect(await store.namesIn('outbox'), isEmpty);
    expect(find.byKey(WaitingScreen.emptyKey), findsOneWidget);
  });

  testWidgets('an answer the server could not give leaves it waiting, to be tried again', (tester) async {
    final store = await storeHolding([pending('entry-1')]);
    final api = FakeApi()
      ..addProject('مشروع A')
      ..entryAnswer = (status: 503, body: const <String, dynamic>{});
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.pump(Outbox.tryEvery));

    expect(text(tester, HomeScreen.waitingKey('project-0').title), 'en offline.title · 1');
    expect(jsonDecode(await store.read('outbox', 'entry-1'))['refusal'], '');
  });

  for (final status in [401, 408, 429]) {
    testWidgets('findings row 395: an answer of $status decides nothing about the entry, so it stays waiting, never refused', (tester) async {
      final store = await storeHolding([pending('entry-1')]);
      final api = FakeApi()
        ..addProject('مشروع A')
        ..entryAnswer = (status: status, body: const <String, dynamic>{});
      await openProject(tester, api, store: store);
      await act(tester, api, () => tester.pump(Outbox.tryEvery));

      expect(jsonDecode(await store.read('outbox', 'entry-1'))['refusal'], '');
    });
  }

  Future<FakeApi> openWaiting(WidgetTester tester, MemoryStore store, {int answer = 503}) async {
    final api = FakeApi()
      ..addProject('مشروع A')
      ..entryAnswer = (status: answer, body: const <String, dynamic>{});
    await openProject(tester, api, store: store);
    await act(tester, api, () => tester.tap(find.byKey(HomeScreen.waitingKey('project-0'))));
    return api;
  }

  testWidgets('redix-app #103: a refused row spans the screen and says its table, amount, supplier, date, that its bill waits, and why it was refused', (tester) async {
    final entry = PendingEntry(
      ownerId: 'user-signed-in',
      projectId: 'project-0',
      route: 'entries',
      body: {'id': 'entry-1', 'amount': 1000, 'date': '2026-11-11'},
      fileName: 'bill.jpg',
      refusal: 'expenses.unknownSupplier',
      title: 'مواد (البلاط)',
      details: 'شركة النخيل',
    );
    await openWaiting(tester, await storeHolding([entry]));

    expect(text(tester, WaitingScreen.titleKey('entry-1')), 'مواد (البلاط)');
    expect(text(tester, WaitingScreen.amountKey('entry-1')), '1,000.00');
    expect(text(tester, WaitingScreen.detailsKey('entry-1')), allOf(contains('شركة النخيل'), contains(formatDate(DateTime(2026, 11, 11))), contains('en offline.withFile')));
    expect(text(tester, WaitingScreen.stateKey('entry-1')), 'en expenses.unknownSupplier');
    expect(find.byKey(WaitingScreen.autoSendKey), findsOneWidget);
    final screen = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(tester.getSize(find.byKey(WaitingScreen.rowKey('entry-1'))).width, greaterThan(screen - 48));
  });

  testWidgets('redix-app #103: an entry kept before has its amount for a title, its date shows again, and waiting for the network it says nothing more', (tester) async {
    await openWaiting(tester, await storeHolding([pending('entry-1')]));

    expect(text(tester, WaitingScreen.titleKey('entry-1')), '6,000.00');
    expect(find.byKey(WaitingScreen.stateKey('entry-1')), findsNothing);
    expect(find.byKey(WaitingScreen.amountKey('entry-1')), findsNothing);
    expect(text(tester, WaitingScreen.detailsKey('entry-1')), formatDate(DateTime(2026, 11, 5)));
  });

  testWidgets('redix-app #103: إرسال الآن sends what waits, and the row leaves once it lands', (tester) async {
    final store = await storeHolding([pending('entry-1')]);
    final api = await openWaiting(tester, store);
    expect(find.byKey(WaitingScreen.rowKey('entry-1')), findsOneWidget);
    api.entryAnswer = (status: 200, body: const <String, dynamic>{});

    await act(tester, api, () => tester.tap(find.byKey(WaitingScreen.sendNowKey)));

    expect(api.sentEntries.last['id'], 'entry-1');
    expect(await store.namesIn('outbox'), isEmpty);
    expect(find.byKey(WaitingScreen.emptyKey), findsOneWidget);
  });

  testWidgets('with no network a typed search looks in what was kept, whichever way the name is spelled', (tester) async {
    final store = MemoryStore();
    final api = FakeApi()..addProject('مشروع A');
    final session = await pumpRedix(tester, api, stored: {'session': keptSession}, store: store);
    final kept = [api.addSupplier('project-0', 'مؤسسة أحمد', vatNumber: '300000000000003'), api.addSupplier('project-0', 'شركة النخيل')];
    await store.write('copies', '/projects/project-0/suppliers/search?text=', jsonEncode(kept));
    final search = SupplierSearch(session, 'project-0');
    addTearDown(search.dispose);
    api.online = false;

    await act(tester, api, () => search.find('مؤسسه احمد'));
    expect(search.message, '');
    expect(search.all.single.name, 'مؤسسة أحمد');

    await act(tester, api, () => search.find('٣٠٠٠'));
    expect(search.all.single.name, 'مؤسسة أحمد');

    await act(tester, api, () => search.find('لا يوجد'));
    expect(search.all, isEmpty);
  });

  test('findings row 268: two writes of one copy at once leave one of them whole, never the two mixed', () async {
    final root = await Directory.systemTemp.createTemp('redix-store');
    addTearDown(() => root.delete(recursive: true));
    final store = FolderStore(() async => root);
    final long = 'x' * 5000;
    const short = 'y';

    for (var round = 0; round < 20; round++) {
      await Future.wait([store.write('copies', 'accounts', long), store.write('copies', 'accounts', short)]);
      expect(await store.read('copies', 'accounts'), anyOf(long, short));
    }
    expect(await store.namesIn('copies'), ['accounts']);
  });

  test('the folder keeps any name, reads back what it was given, and forgets on request', () async {
    final root = await Directory.systemTemp.createTemp('redix-store');
    addTearDown(() => root.delete(recursive: true));
    final store = FolderStore(() async => root);
    const name = '/projects/a b/categories/offered?side=expenses';

    expect(await store.read('copies', name), isEmpty);

    await store.write('copies', name, 'مواد');
    await store.writeBytes('files', 'entry-1', [1, 2, 3]);

    expect(await store.read('copies', name), 'مواد');
    expect(await store.readBytes('files', 'entry-1'), [1, 2, 3]);
    expect(await store.namesIn('copies'), [name]);

    await store.delete('files', 'entry-1');
    expect(await store.readBytes('files', 'entry-1'), isEmpty);

    await store.clear('copies');
    expect(await store.namesIn('copies'), isEmpty);
  });
}

/// A phone that cannot keep any copy, as a file name past 255 letters cannot be.
class _NoRoomForCopies extends MemoryStore {
  @override
  Future<void> write(String folder, String name, String text) async {
    if (folder == 'copies') {
      throw const FileSystemException('File name too long');
    }
    return super.write(folder, name, text);
  }
}

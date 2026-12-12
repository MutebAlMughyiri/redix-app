// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/attachments/picked_file.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/entries/add_entry_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/entries/entries_screen.dart';
import 'package:redix/sharing/share_screen.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/screen_title.dart';
import 'package:redix/ui/search_line.dart';

import '../app_harness.dart';

PickedFile _picture() => PickedFile('invoice.png', '', Uint8List.fromList(onePixelPng));

void main() {
  setUp(() => config.apply({'codeLifetimeMinutes': '2'}));
  Future<({FakeApi api, FakeCapture capture})> share(WidgetTester tester, void Function(FakeApi api) arrange, {PickedFile? file, List<String> permissions = field, bool signedIn = true, Size screen = const Size(800, 2400), double textScale = 1}) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة الغربية']);
    api.addItem(api.addCategory('project-0', 'التشطيب'), 'اللياسة');
    arrange(api);
    final capture = FakeCapture();
    await pumpRedix(tester, api, stored: signedIn ? {'session': keptSession} : const {}, capture: capture);
    capture.share(file ?? _picture());
    await act(tester, api, () async {});
    return (api: api, capture: capture);
  }

  /// The entries the share screen lists, by their row's key, in their order.
  List<String> listed() => idsKeyedBy(EntriesScreen.rowKey);

  testWidgets('AC-49.1, FR-49, AC-49.6, AC-49.7, D3: a shared file opens the share screen with the file, its middle القيود\'s list and its search, asking the API only entries that take a file', (tester) async {
    final (:api, capture: _) = await share(tester, (api) => api..addEntry(id: 'entry-1')..addEntry(id: 'entry-2', takesAFile: false));

    expect(tester.widget<Text>(find.byKey(ScreenTitle.titleKey)).data, 'en share.title');
    expect(find.byKey(ShareScreen.pictureKey), findsOneWidget);
    expect(find.byKey(SearchLine.searchKey), findsOneWidget);
    expect(api.entryQueries.last['attachable'], ['true']);
    expect(listed(), ['entry-1']);
  });

  testWidgets('findings row 211 (the owner, 13 Nov 2026): the shared picture\'s preview is a quarter of the screen\'s height, never a fixed number', (tester) async {
    await share(tester, (api) {});

    expect(tester.getSize(find.byKey(ShareScreen.pictureKey)).height, 2400 / 4);
  });

  testWidgets('AC-49.1: not signed in, sign in comes first and the share screen continues with the file', (tester) async {
    final (:api, :capture) = await share(tester, (api) {}, signedIn: false);
    expect(capture.cameraOpened, 0);
    expect(find.byKey(SignInScreen.loginKey), findsOneWidget);

    await signIn(tester, api);

    expect(find.byKey(ShareScreen.pictureKey), findsOneWidget);
  });

  testWidgets('without a project to enter in, the screen says so', (tester) async {
    await share(tester, (api) {}, permissions: member);

    expect(find.byKey(ShareScreen.noProjectKey), findsOneWidget);
  });

  testWidgets('with more than one project, the person chooses, and the list is the project chosen', (tester) async {
    final (:api, capture: _) = await share(tester, (api) => api.addProject('مشروع B', permissions: field, units: ['الفلة']));

    expect(find.byKey(ShareScreen.projectKey('project-0')), findsOneWidget);
    await act(tester, api, () => tester.tap(find.byKey(ShareScreen.projectKey('project-1'))));

    expect(api.sentReads, contains('/projects/project-1/entries'));
  });

  testWidgets('leaving lets go of the file', (tester) async {
    final (:api, capture: _) = await share(tester, (api) {});
    expect(tester.widget<IconButton>(find.byKey(ShareScreen.closeKey)).tooltip, 'en common.cancel', reason: 'redix-app #110 R6: an icon alone says its word');

    await act(tester, api, () => tester.tap(find.byKey(ShareScreen.closeKey)));

    expect(find.byKey(ShareScreen.pictureKey), findsNothing);
    expect(find.byKey(ProjectsScreen.titleKey), findsOneWidget);
  });

  testWidgets('findings row 254: on a small phone with large text the picture scrolls away, so the list still has room', (tester) async {
    final (:api, capture: _) = await share(tester, (api) {
      api
        ..addEntry(id: 'entry-before')
        ..addEntry(id: 'entry-other');
    }, screen: const Size(360, 640), textScale: 2);

    await act(tester, api, () => tester.drag(find.byKey(ShareScreen.scrollKey), const Offset(0, -600)));

    expect(tester.getRect(find.byKey(EntriesScreen.rowKey('entry-other'))).overlaps(tester.getRect(find.byKey(ShareScreen.scrollKey))), isTrue);
  });

  testWidgets('findings row 303: nothing is chosen until the person chooses an entry, and the attach button waits', (tester) async {
    await share(tester, (api) => api.addEntry(id: 'entry-1'));

    expect(find.byKey(ShareScreen.attachKey), findsNothing);
    expect(listed(), ['entry-1']);
  });

  testWidgets('findings row 268: with the keyboard up and an entry chosen, scrolling back to the picture squeezes nothing, and the search stays over the list', (tester) async {
    final (:api, capture: _) = await share(tester, (api) => api.addEntry(id: 'entry-1', status: 'approved', amount: 5000), screen: const Size(411, 914));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    final row = find.byKey(EntriesScreen.rowKey('entry-1'), skipOffstage: false);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await act(tester, api, () => tester.tap(row));

    expect(tester.getRect(find.byKey(SearchLine.searchKey)).bottom, lessThanOrEqualTo(tester.getRect(row).top));
    await tester.drag(row, const Offset(0, 900));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(ShareScreen.pictureKey).hitTestable(), findsOneWidget);
  });

  testWidgets('R3, D3: what is typed in the search is asked of the API, with only the entries that take a file', (tester) async {
    final (:api, capture: _) = await share(tester, (api) {
      api
        ..addEntry(id: 'entry-1', tableName: 'بلاط الارضيات')
        ..addEntry(id: 'entry-2', tableName: 'رمل');
    });

    await searchFor(tester, api, 'بلاط');

    expect(api.entryQueries.last['text'], ['بلاط']);
    expect(api.entryQueries.last['attachable'], ['true']);
    expect(listed(), ['entry-1']);
  });

  testWidgets('AC-49.5, D15: attaching to an approved entry keeps the file, puts it on the entry, names the entry in the bar, and lets go of the file', (tester) async {
    final (:api, capture: _) = await share(tester, (api) => api.addEntry(id: 'entry-1', status: 'approved', tableName: 'بلاط الارضيات'));

    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-1'))));
    await act(tester, api, () => tester.tap(find.byKey(ShareScreen.attachKey)));

    expect(api.sentAttachments, hasLength(1));
    expect(api.sentInvoices.single.$1, 'entry-1');
    expect(api.sentInvoices.single.$2.keys, ['attachmentId']);
    expect(tester.widget<Text>(find.byKey(messageKeyOf('share.attached').label)).data, 'en share.attached بلاط الارضيات');
    expect(find.byKey(ShareScreen.pictureKey), findsNothing);
  });

  testWidgets('BR-22, G1: a file already on another entry is refused, and the person stays', (tester) async {
    final (:api, capture: _) = await share(tester, (api) {
      api
        ..addEntry(id: 'entry-1')
        ..invoiceAnswer = (status: 409, code: 'invoiceAlreadyAttached');
    });

    await act(tester, api, () => tester.tap(find.byKey(EntriesScreen.rowKey('entry-1'))));
    await act(tester, api, () => tester.tap(find.byKey(ShareScreen.attachKey)));

    expect(tester.widget<Text>(find.byKey(ShareScreen.messageKey)).data, 'en share.invoiceAlreadyAttached');
    expect(find.byKey(ShareScreen.pictureKey), findsOneWidget);
  });

  testWidgets('UC-046, findings row 518: a new expense opens with the shared file, not the camera, shown once a table asks a file', (tester) async {
    final (:api, :capture) = await share(tester, (api) {});

    await act(tester, api, () => tester.tap(find.byKey(ShareScreen.newEntryKey)));
    expect(find.byKey(AddEntryScreen.invoicePictureKey), findsNothing);
    await pickTable(tester, api, FakeApi.firstTableOf(api.categories['project-0']!.expand((category) => category['items']! as List<Map<String, Object>>).single));

    expect(capture.cameraOpened, 0);
    expect(find.byKey(AddEntryScreen.invoicePictureKey), findsOneWidget);
  });
}

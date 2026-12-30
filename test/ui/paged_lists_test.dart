// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/approvals/approvals_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/contracts/contract.dart';
import 'package:redix/contracts/contracts_screen.dart';
import 'package:redix/documents/documents_screen.dart';
import 'package:redix/notifications/notifications_bell.dart';
import 'package:redix/notifications/notifications_screen.dart';
import 'package:redix/projects/registered_projects_screen.dart';
import 'package:redix/reports/reports_screen.dart';
import 'package:redix/suppliers/suppliers_screen.dart';
import 'package:redix/ui/api_list_body.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/users/join_requests_screen.dart';
import 'package:redix/users/permission_requests_screen.dart';

import '../app_harness.dart';

/// A list read a page at a time: its name in the tests, the screen showing it, the API address it reads, and the five rows it is given, by the key the next page's
/// `before` names them with.
typedef PagedCase = ({String name, String screen, String address, List<String> Function(FakeApi api) fiveRows});

/// redix-api #235: every list that can grow comes a page at a time, `pageSize` rows, and the page after its last row as the person scrolls to its end, with no button
/// (R1, R5); a page whose `before` the list no longer holds reads it again from its first page (D6).
void main() {
  final cases = <PagedCase>[
    (
      name: 'the suppliers',
      screen: SuppliersScreen.pathOf('project-0'),
      address: '/projects/project-0/suppliers',
      fiveRows: (api) => [for (var row = 0; row < 5; row++) api.addSupplier('project-0', 'مورد $row')['id']! as String],
    ),
    (
      name: 'the contracts',
      screen: ContractsScreen.pathOf('project-0'),
      address: '/projects/project-0/contracts',
      fiveRows: (api) => [for (var row = 0; row < 5; row++) api.addContract('project-0', 'عقد $row')['id']! as String],
    ),
    (
      name: 'the documents',
      screen: DocumentsScreen.pathOf('project-0'),
      address: '/projects/project-0/documents',
      fiveRows: (api) => [
        for (var row = 0; row < 5; row++)
          (api.documentRows..add({
                'id': 'document-$row',
                'name': 'مخطط $row',
                'group': '',
                'attachmentId': 'attachment-$row',
                'fileName': 'plan-$row.pdf',
                'contentType': 'application/pdf',
                'sizeBytes': 4,
                'uploadedAt': '2026-11-07T20:00:00Z',
              }))
              .last['id']! as String,
      ],
    ),
    (
      name: 'what waits for approval',
      screen: ApprovalsScreen.pathOf('project-0'),
      address: '/projects/project-0/entries/pending',
      fiveRows: (api) => [for (var row = 0; row < 5; row++) api.addPending(number: row + 1)['id']! as String],
    ),
    (
      name: 'the periodic reports',
      screen: ReportsScreen.pathOf('project-0'),
      address: '/projects/project-0/periodic-reports',
      fiveRows: (api) => [
        for (var number = 5; number > 0; number--) '${(api.periodicRows..add({'number': number, 'issuedAt': '2026-11-05T20:00:00Z', 'expenses': 140})).last['number']}',
      ],
    ),
    (
      name: 'the join requests',
      screen: JoinRequestsScreen.pathOf('project-0'),
      address: '/projects/project-0/join-requests',
      fiveRows: (api) => [
        for (var row = 0; row < 5; row++)
          (api.joinRequestRows..add({'id': 'joiner-$row', 'displayName': 'سارة $row', 'email': 'sara$row@example.com', 'mobile': '0500000000', 'askedAt': '2026-12-08T10:00:00Z'})).last['id']! as String,
      ],
    ),
    (
      name: 'the permission requests',
      screen: PermissionRequestsScreen.pathOf('project-0'),
      address: '/projects/project-0/permission-requests',
      fiveRows: (api) => [for (var row = 0; row < 5; row++) (api.waitingPermissionRequests..add(FakeApi.permissionRequestRow(id: 'request-$row'))).last['id']! as String],
    ),
    (
      name: 'the notifications',
      screen: NotificationsScreen.path,
      address: '/notifications',
      fiveRows: (api) {
        for (var row = 0; row < 5; row++) {
          api.addNotification();
        }
        return [for (final row in api.notificationRows) row['id']! as String];
      },
    ),
    (
      name: 'the projects registered',
      screen: RegisteredProjectsScreen.path,
      address: '/projects/registered',
      fiveRows: (api) {
        for (var row = 0; row < 5; row++) {
          api.addRegistered('مشروع $row');
        }
        return [for (final project in api.registered) project['id']! as String];
      },
    ),
  ];

  setUp(() => config.apply({'pageSize': '3'}));
  tearDown(() => config.apply({}));

  /// What each read of [address] asked as its `before`: none for a first page.
  List<String?> befores(FakeApi api, String address) => [for (final read in api.pageReads) if (read.path == address) read.queryParameters['before']];

  /// The project's home, managed by whoever holds every permission, with [arrange] given before it opens, and then the screen [screen].
  Future<FakeApi> openList(WidgetTester tester, String screen, void Function(FakeApi api) arrange) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    api.permissions = admin;
    arrange(api);
    await openProject(tester, api);
    await openFromTheHome(tester, api, screen);
    return api;
  }

  for (final paged in cases) {
    testWidgets('redix-api #235 R1, R5: ${paged.name} come a page at a time, and the page after the last row as the person scrolls to the end', (tester) async {
      late List<String> rows;
      final api = await openList(tester, paged.screen, (api) => rows = paged.fiveRows(api));
      expect(befores(api, paged.address), [null], reason: 'R1: opening reads the first page alone');

      await scrollToEnd(tester, api);

      expect(befores(api, paged.address), [null, rows[2]]);
    });
  }

  testWidgets('redix-api #235 D6: a next page whose before the list no longer holds reads the list again from its first page', (tester) async {
    late List<String> rows;
    final api = await openList(tester, SuppliersScreen.pathOf('project-0'), (api) {
      rows = cases.first.fiveRows(api);
      api.changedUnder.add('/projects/project-0/suppliers');
    });

    await scrollToEnd(tester, api);

    expect(befores(api, '/projects/project-0/suppliers'), [null, rows[2], null]);
  });

  /// How many times [api] was asked [path].
  int readsOf(FakeApi api, String path) => api.sentReads.where((read) => read == path).length;

  testWidgets('redix-api #235 D7: a search asks the API, which finds a row of a page not read yet', (tester) async {
    late List<String> rows;
    final api = await openList(tester, SuppliersScreen.pathOf('project-0'), (api) => rows = cases.first.fiveRows(api));

    await searchFor(tester, api, 'مورد 4');

    expect(api.pageReads.last.queryParameters['text'], 'مورد 4');
    expect(find.byKey(SuppliersScreen.nameKey(rows[4])), findsOneWidget);
  });

  testWidgets('redix-api #235 D7: a search the API finds nothing for says there is none', (tester) async {
    final api = await openList(tester, SuppliersScreen.pathOf('project-0'), cases.first.fiveRows);

    await searchFor(tester, api, 'مقاول');

    expect(text(tester, ApiListBody.emptyKey), 'en suppliers.empty');
  });

  testWidgets("redix-api #235 D7: a filter counts the API's rows, those of pages not read yet among them", (tester) async {
    final api = await openList(tester, ContractsScreen.pathOf('project-0'), cases[1].fiveRows);

    await openFilters(tester, api);

    expect(text(tester, ContractsScreen.filterKey(ContractFilter.all).label), 'en contracts.filterAll · 5');
  });

  testWidgets('redix-api #235 D7: reading the next page reads no count again', (tester) async {
    final api = await openList(tester, ContractsScreen.pathOf('project-0'), cases[1].fiveRows);

    await scrollToEnd(tester, api);

    expect(readsOf(api, '/projects/project-0/contracts/count'), 1);
  });

  testWidgets('redix-api #235 D7: Select all ticks every row read so far', (tester) async {
    final api = await openList(tester, ApprovalsScreen.pathOf('project-0'), cases[3].fiveRows);

    await act(tester, api, () => tester.tap(find.byKey(ApprovalsScreen.selectAllKey)));

    expect(text(tester, ApprovalsScreen.approveSelectedKey.label), 'en approvals.approveSelected · 3');
  });

  testWidgets('redix-api #235 D7: Approve selected after Select all sends no row of a page not read', (tester) async {
    late List<String> rows;
    final api = await openList(tester, ApprovalsScreen.pathOf('project-0'), (api) => rows = cases[3].fiveRows(api));

    await act(tester, api, () => tester.tap(find.byKey(ApprovalsScreen.selectAllKey)));
    await act(tester, api, () => tester.tap(find.byKey(ApprovalsScreen.approveSelectedKey)));

    expect(api.sentApprovals.single, rows.take(3));
  });

  testWidgets('redix-api #235 D7: with no network, a list opened again shows the first page it kept', (tester) async {
    late List<String> rows;
    final api = await openList(tester, SuppliersScreen.pathOf('project-0'), (api) => rows = cases.first.fiveRows(api));
    await scrollToEnd(tester, api);
    await act(tester, api, () => tester.pageBack());

    api.online = false;
    await openFromTheHome(tester, api, SuppliersScreen.pathOf('project-0'));

    expect(find.byKey(SuppliersScreen.nameKey(rows[2])), findsOneWidget);
  });

  testWidgets('redix-api #235 D7: with no network, a list opened again keeps no row of a page after the first', (tester) async {
    late List<String> rows;
    final api = await openList(tester, SuppliersScreen.pathOf('project-0'), (api) => rows = cases.first.fiveRows(api));
    await scrollToEnd(tester, api);
    await act(tester, api, () => tester.pageBack());

    api.online = false;
    await openFromTheHome(tester, api, SuppliersScreen.pathOf('project-0'));

    expect(find.byKey(SuppliersScreen.nameKey(rows[3])), findsNothing);
  });

  testWidgets("redix-api #235 D7: the bell counts the API's own count of what was not seen, past the first page of notifications", (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    for (var row = 0; row < 5; row++) {
      api.addNotification();
    }
    await pumpRedix(tester, api, stored: {'session': keptSession});

    expect((tester.widget<Badge>(find.byKey(NotificationsBell.buttonKey.label)).label! as Text).data, '5');
  });

  testWidgets('redix-api #235 D7: the bell reads no notification, only their count', (tester) async {
    final api = FakeApi()..addProject('مشروع A');
    api.addNotification();
    await pumpRedix(tester, api, stored: {'session': keptSession});

    expect(readsOf(api, '/notifications'), 0);
    expect(readsOf(api, '/notifications/unread'), 1);
  });
}

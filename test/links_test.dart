// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:redix/accounts/accounts_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/ui/screen_title.dart';

import 'app_harness.dart';

void main() {
  testWidgets('findings row 396: a link to a project screen opened with no project attached finds its project in the list, and a report number that is no number breaks nothing', (tester) async {
    final api = FakeApi()..addProject('مشروع A', permissions: managerAndFinance);
    await pumpRedix(tester, api, stored: {'session': keptSession});

    await act(tester, api, () async => GoRouter.of(tester.element(find.byKey(ProjectsScreen.sharedSettingsKey))).go(AccountsScreen.pathOf('project-0')));
    expect(tester.takeException(), isNull);
    expect(find.byKey(ScreenTitle.titleKey), findsOneWidget);

    await act(tester, api, () async => GoRouter.of(tester.element(find.byKey(ScreenTitle.titleKey))).go('/projects/project-0/reports/periodic/abc'));
    expect(tester.takeException(), isNull);
  });
}

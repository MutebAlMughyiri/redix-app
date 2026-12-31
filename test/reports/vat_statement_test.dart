// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/reports/quarter_picker.dart';
import 'package:redix/reports/report_file_kind.dart';
import 'package:redix/reports/file_handling.dart';
import 'package:redix/reports/report_file_buttons.dart';
import 'package:redix/reports/vat_statement_screen.dart';
import 'package:redix/reports/year_chips.dart';
import 'package:redix/ui/part_keys.dart';

import '../app_harness.dart';

void main() {
  Future<FakeApi> openVat(WidgetTester tester, void Function(FakeApi api) arrange, {List<String> permissions = managerAndFinance}) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi()..addProject('مشروع A', permissions: permissions, units: ['الفلة'], startDate: '2025-01-01');
    arrange(api);
    await openProject(tester, api);
    await openFromTheHome(tester, api, VatStatementScreen.pathOf('project-0'));
    return api;
  }

  /// The address of the statement of [period] and of its file of [kind] when one is given.
  String addressOf((DateTime, DateTime) period, [String kind = '']) =>
      '/projects/project-0/vat-statement${kind.isEmpty ? '' : '/$kind'}?from=${apiDate(period.$1)}&to=${apiDate(period.$2)}';

  final thisQuarter = quarterOf(riyadhToday());
  final third = (DateTime(2026, 7), DateTime(2026, 9, 30));

  group('UC-056', () {
    testWidgets('redix-app #113: the page opens on this quarter and lists its approved expenses, with how many they are, their total and how many have no file', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1, 2], withoutFiles: 1));

      expect(api.vatReads.single, addressOf(thisQuarter));
      expect(find.byKey(VatStatementScreen.rowKey(1)), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(VatStatementScreen.rowKey(2).title)).data, 'Tiles 2');
      expect(tester.widget<Text>(find.byKey(VatStatementScreen.countKey)).data, 'en reports.entriesCount 2');
      expect(tester.widget<Text>(find.byKey(VatStatementScreen.totalKey)).data, contains('230'));
      expect(tester.widget<Text>(find.byKey(VatStatementScreen.withoutFilesKey)).data, 'en vat.withoutFiles 1');
      expect(tester.widget<ChoiceChip>(find.byKey(QuarterPicker.quarterKey((thisQuarter.$1.month - 1) ~/ 3 + 1))).selected, isTrue);
    });

    testWidgets('redix-app #113: an empty period lists nothing and grays both downloads, saying it holds no approved expense', (tester) async {
      await openVat(tester, (api) {});

      expect(find.byKey(VatStatementScreen.emptyKey), findsOneWidget);
      expect(find.byKey(VatStatementScreen.countKey), findsNothing);
      final name = VatStatementScreen.fileNameOf(thisQuarter);
      for (final kind in [ReportFileKind.excel, ReportFileKind.vatFiles]) {
        expect(isEnabled(tester, ReportFileButtons.buttonKey(name, kind)), isFalse);
        expect(reasonOf(tester, ReportFileButtons.buttonKey(name, kind)), 'en vat.empty');
      }
    });

    testWidgets('AC-32.2: a quarter button fills the period with its first and its last day, and the workbook is of that period', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]));

      await act(tester, api, () => tester.tap(find.byKey(YearChips.yearKey(2026))));
      await act(tester, api, () => tester.tap(find.byKey(QuarterPicker.quarterKey(3))));
      await act(tester, api, () => tester.tap(find.byKey(ReportFileButtons.buttonKey('vat-2026-07-01-2026-09-30', ReportFileKind.excel))));
      await act(tester, api, () => tester.tap(find.byKey(ReportFileButtons.handingKey('vat-2026-07-01-2026-09-30', ReportFileKind.excel, FileHandling.save))));

      expect(api.vatReads.last, addressOf(third));
      expect(tester.widget<ChoiceChip>(find.byKey(QuarterPicker.quarterKey(3))).selected, isTrue);
      expect(api.sentFileReads.single, addressOf(third, 'xlsx'));
    });

    testWidgets('redix-app #113: a year chosen only changes whose quarters the buttons fill: the period and its statement stay as they were', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]));

      await act(tester, api, () => tester.tap(find.byKey(YearChips.yearKey(2025))));

      expect(api.vatReads, [addressOf(thisQuarter)]);
      for (var quarter = 1; quarter <= 4; quarter++) {
        expect(tester.widget<ChoiceChip>(find.byKey(QuarterPicker.quarterKey(quarter))).selected, isFalse);
      }
    });

    testWidgets('AC-32.2: a period never ends before it starts: a first day after the last moves the last day to it', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]));
      final day = riyadhToday().add(const Duration(days: 120));
      final typed = '${day.month.toString().padLeft(2, '0')}/${day.day.toString().padLeft(2, '0')}/${day.year}';

      await act(tester, api, () => tester.tap(find.byKey(VatStatementScreen.fromKey)));
      await act(tester, api, () => tester.tap(find.byIcon(Icons.edit_outlined)));
      await tester.enterText(find.byType(TextField).last, typed);
      await act(tester, api, () => tester.tap(find.text('OK')));

      expect(api.vatReads.last, addressOf((day, day)));
    });

    testWidgets('the owner, 31 Dec 2026, redix-api #225 row 689: a period runs two years at most: a first day more than two years before the last moves the last day '
        'to two years less a day after it', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]));
      final latest = DateTime(DateTime.now().year + 1, 12, 31);

      await act(tester, api, () => tester.tap(find.byKey(VatStatementScreen.toKey)));
      await act(tester, api, () => tester.tap(find.byIcon(Icons.edit_outlined)));
      await tester.enterText(find.byType(TextField).last, '12/31/${latest.year}');
      await act(tester, api, () => tester.tap(find.text('OK')));
      await act(tester, api, () => tester.tap(find.byKey(VatStatementScreen.fromKey)));
      await act(tester, api, () => tester.tap(find.byIcon(Icons.edit_outlined)));
      await tester.enterText(find.byType(TextField).last, '01/01/2025');
      await act(tester, api, () => tester.tap(find.text('OK')));

      expect(api.vatReads.last, addressOf((DateTime(2025), DateTime(2026, 12, 31))));
    });

    testWidgets('redix-app #113: the files of the period shown are taken as one ZIP', (tester) async {
      final api = await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]));
      final name = VatStatementScreen.fileNameOf(thisQuarter);

      await act(tester, api, () => tester.tap(find.byKey(ReportFileButtons.buttonKey(name, ReportFileKind.vatFiles))));
      await act(tester, api, () => tester.tap(find.byKey(ReportFileButtons.handingKey(name, ReportFileKind.vatFiles, FileHandling.save))));

      expect(api.sentFileReads.single, addressOf(thisQuarter, 'zip'));
    });

    testWidgets('redix-app #113: while a file is missing the ZIP is gray naming its entry, as the ZIP refuses, and the workbook is still taken', (tester) async {
      await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1, 2], entryMissingAFile: 2));
      final name = VatStatementScreen.fileNameOf(thisQuarter);

      expect(isEnabled(tester, ReportFileButtons.buttonKey(name, ReportFileKind.vatFiles)), isFalse);
      expect(reasonOf(tester, ReportFileButtons.buttonKey(name, ReportFileKind.vatFiles)), 'en vat.attachmentMissing 2');
      expect(isEnabled(tester, ReportFileButtons.buttonKey(name, ReportFileKind.excel)), isTrue);
    });

    testWidgets('redix-api #131, #208 R3: without downloadVatStatement the list shows and both downloads show gray, never hidden', (tester) async {
      await openVat(tester, (api) => api.vatAnswer = vatStatementOf([1]), permissions: reader);
      final name = VatStatementScreen.fileNameOf(thisQuarter);

      expect(find.byKey(VatStatementScreen.rowKey(1)), findsOneWidget);
      for (final kind in [ReportFileKind.excel, ReportFileKind.vatFiles]) {
        expect(isEnabled(tester, ReportFileButtons.buttonKey(name, kind)), isFalse);
      }
    });

    testWidgets('redix-api #106 R12: whoever does not see every table is told why, and the statement is not read', (tester) async {
      final api = await openVat(tester, (api) => api.projects.single['unseenTables'] = ['table-1']);

      expect(find.byKey(VatStatementScreen.refusalKey), findsOneWidget);
      expect(api.vatReads, isEmpty);
    });
  });
}

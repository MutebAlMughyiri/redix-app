// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/amount_line.dart';
import '../ui/api_object_body.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../ui/refusal_text.dart';
import '../ui/row_stripe.dart';
import '../ui/screen_title.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'quarter_picker.dart';
import 'report_files.dart';
import 'report_file_kind.dart';
import 'report_file_buttons.dart';
import 'vat_statement.dart';

/// The VAT refund page (UC-056, the owner, 28 Dec 2026, redix-app #113): a row of years, the quarters of the year chosen, which fill the days, the days themselves,
/// then the period's approved purchases and contract payments, oldest first, with how many they are, their total and how many have no file, and the statement's
/// workbook and its files' ZIP, both gray for an empty period. Read only, as the web's VAT refund page.
class VatStatementScreen extends StatefulWidget {
  /// The statement of [project], read through what [openStatement] opens and handed out through [files].
  const VatStatementScreen({super.key, required this.project, required this.openStatement, required this.files});

  /// The project.
  final Project project;

  /// Opens the statement this screen reads and disposes as it closes.
  final VatStatement Function() openStatement;

  /// The way to its files.
  final ReportFiles files;

  /// The address of the screen.
  static const path = '/projects/:projectId/reports/vat';

  /// The address of the screen for the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/reports/vat';

  /// The name the statement gives its files for [period], from its first to its last day (AC-32.2).
  static String fileNameOf((DateTime, DateTime) period) => 'vat-${apiDate(period.$1)}-${apiDate(period.$2)}';

  /// The last day a period starting on [from] may cover: two years on, less a day, as the API's `reports.LastVatDay` refuses a later one (the owner, 31 Dec 2026,
  /// redix-api #225 row 689).
  static DateTime lastDayFrom(DateTime from) => DateTime(from.year + 2, from.month, from.day - 1);

  /// The period from [from] to [to], its last day held between its first (AC-32.2) and [lastDayFrom] (redix-api #225 row 689): moved to the nearer of them when outside.
  static (DateTime, DateTime) periodOf(DateTime from, DateTime to) => (from, to.isBefore(from) ? from : (to.isAfter(lastDayFrom(from)) ? lastDayFrom(from) : to));

  /// The first day of the period.
  static const fromKey = Key('vat.from');

  /// The last day of the period.
  static const toKey = Key('vat.to');

  /// The expense of the entry [number].
  static Key rowKey(int number) => Key('vat.row.$number');

  /// How many expenses the period holds.
  static const countKey = Key('vat.count');

  /// Their total.
  static const totalKey = Key('vat.total');

  /// How many of them have no file.
  static const withoutFilesKey = Key('vat.withoutFiles');

  /// What it says of a period with no approved expense.
  static const emptyKey = Key('vat.empty');

  /// Why the statement cannot be shown: it needs every table seen (redix-api #106 R12).
  static const refusalKey = Key('vat.refusal');

  @override
  State<VatStatementScreen> createState() => _VatStatementScreenState();
}

class _VatStatementScreenState extends State<VatStatementScreen> {
  late final _statement = widget.openStatement();
  late final _today = widget.project.todayBy(widget.files.clock);
  late var _year = _today.year;
  late var _period = quarterOf(_today);

  /// The latest day either picker offers: the end of next year.
  late final _latest = DateTime(DateTime.now().year + 1, 12, 31);

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    _statement.dispose();
    super.dispose();
  }

  /// Reads the statement of the period, which only whoever sees every table may see (redix-api #106 R12), as the web's page asks it.
  void _read() {
    if (widget.project.seesEveryTable) {
      _statement.readPeriod(_period.$1, _period.$2);
    }
  }

  /// Shows the period [period] and reads its statement.
  void _show((DateTime, DateTime) period) {
    setState(() => _period = period);
    _read();
  }

  /// Asks for a day from [first] to [last], starting at [current], and shows the period [periodOf] makes of it.
  Future<void> _pick(DateTime current, DateTime first, DateTime last, (DateTime, DateTime) Function(DateTime day) periodOf) async {
    final chosen = await showDatePicker(context: context, initialDate: current, firstDate: first, lastDate: last);
    if (chosen != null && mounted) {
      _show(periodOf(chosen));
    }
  }

  Widget _row(VatExpense expense, int index, Words words) => RowStripe(
    index: index,
    child: ListTile(
      key: VatStatementScreen.rowKey(expense.number),
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(expense.description, key: VatStatementScreen.rowKey(expense.number).title),
      subtitle: Text(
        partsLine([words.entriesNumberOf.fill(['${expense.number}']), formatDate(expense.date), expense.party, expense.vatNumber]),
        key: VatStatementScreen.rowKey(expense.number).subtitle,
      ),
      trailing: Text(formatMoney(expense.total), key: VatStatementScreen.rowKey(expense.number).trailing),
    ),
  );

  /// The workbook and the ZIP of [statement], then its expenses with how many they are, their total and how many have no file. The workbook is gray without
  /// DownloadVatStatement, then for an empty period, and the ZIP also while a file is missing, naming its entry, as the ZIP itself refuses (the owner, 28 Dec 2026).
  Widget _statementOf(VatStatementFigures statement, Words words) {
    final lacking = widget.project.wholeLacking(Permission.downloadVatStatement, words);
    final fileReason = lacking.isEmpty && statement.expenses.isEmpty ? words.vatEmpty : lacking;
    final filesReason = fileReason.isEmpty && statement.entryMissingAFile != 0 ? words.vatAttachmentMissing.fill(['${statement.entryMissingAFile}']) : fileReason;
    final address = '/projects/${widget.project.id}/vat-statement?from=${apiDate(_period.$1)}&to=${apiDate(_period.$2)}';
    final name = VatStatementScreen.fileNameOf(_period);
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ReportFileButtons(files: widget.files, address: address, name: name, reason: fileReason, kinds: const [ReportFileKind.excel]),
            ReportFileButtons(files: widget.files, address: address, name: name, reason: filesReason, kinds: const [ReportFileKind.vatFiles]),
          ],
        ),
        if (statement.expenses.isEmpty)
          Text(words.vatEmpty, key: VatStatementScreen.emptyKey, textAlign: TextAlign.center)
        else ...[
          for (final (index, expense) in statement.expenses.indexed) _row(expense, index, words),
          const Divider(),
          Text(words.reportsEntriesCount.fill(['${statement.count}']), key: VatStatementScreen.countKey, style: theme.bodySmall),
          amountLine(VatStatementScreen.totalKey, words.reportsTotal, formatHeadlineMoney(statement.total, words), labelStyle: theme.titleSmall, amountStyle: theme.titleSmall),
          Text(words.vatWithoutFiles.fill(['${statement.withoutFiles}']), key: VatStatementScreen.withoutFilesKey, style: theme.bodySmall),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final refusal = widget.project.wholeLacking(Permission.seeVat, words);
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.vatTitle, subject: widget.project.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (refusal.isNotEmpty)
            refusalText(context, refusal, VatStatementScreen.refusalKey)
          else ...[
            QuarterPicker(
              year: _year,
              period: _period,
              firstYear: widget.project.startDate.year,
              onYear: (year) => setState(() => _year = year),
              onQuarter: _show,
            ),
            const SizedBox(height: AppGap.medium),
            PickerField(
              key: VatStatementScreen.fromKey,
              label: words.vatFrom,
              value: formatDate(_period.$1),
              onTap: () => _pick(_period.$1, DateTime(widget.project.startDate.year), _latest, (day) => VatStatementScreen.periodOf(day, _period.$2)),
            ),
            const SizedBox(height: AppGap.small),
            PickerField(
              key: VatStatementScreen.toKey,
              label: words.vatTo,
              value: formatDate(_period.$2),
              onTap: () => _pick(_period.$2, _period.$1, VatStatementScreen.periodOf(_period.$1, _latest).$2, (day) => (_period.$1, day)),
            ),
            const SizedBox(height: AppGap.medium),
            ApiObjectBody(object: _statement, builder: (statement) => _statementOf(statement, words)),
          ],
        ],
      ),
    );
  }
}

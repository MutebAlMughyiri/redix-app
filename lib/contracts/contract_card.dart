// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../reports/item_report_screen.dart';
import '../reports/report_files.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../words/words.dart';
import 'contract.dart';
import 'contracts.dart';
import 'contracts_screen.dart';
import '../ui/labelled_figure.dart';
import '../ui/app_color.dart';
import '../ui/row_menu.dart';

/// One contract: its name and item, how it stands, its value, paid and remaining, with a bar of how much is paid. Tapped, it opens its own table (the owner, 12 Nov
/// 2026) for whoever holds «يرى تقارير العقود» and sees the table; anyone else reads why under its name (redix-api #208 R7, R13). Its ⋮ holds what can be done to it, each gray without its permission, and its PDF and Excel, gray with the reason for whoever
/// does not see its report first, then for whoever does not hold «تنزيل التقارير» (redix-api #131: gray, never hidden; findings row 527).
class ContractCard extends StatelessWidget {
  /// The card of [contract] in [project], changed through [contracts] by whoever keeps its settings, where [onAmend] opens its dialog; its files are got
  /// through [files].
  const ContractCard({super.key, required this.contract, required this.project, required this.contracts, required this.onAmend, required this.files});

  /// The contract this card shows.
  final Contract contract;

  /// Its project, whose permissions say what the signed-in user may do with it: change it, open its own table, a contract's report, and take its files
  /// (redix-api #131).
  final Project project;

  /// The way to change it.
  final Contracts contracts;

  /// Opens the dialog that amends it.
  final VoidCallback onAmend;

  /// The way to its files.
  final ReportFiles files;

  /// Its report's address, which its files are named after.
  String get _address => ItemReportScreen.contractPathOf(project.id, contract.id);

  /// What waits for approval and, unless the value is open, what remains once it is approved: the figure Add entry works from.
  String _waitingLine(Words words) => partsLine([
    '${words.contractsPending} ${formatMoney(contract.pending)}',
    if (!contract.hasNoValue) '${formatMoney(contract.remainingAfterApproval)} ${words.contractsAfterApproval}',
  ]);

  String _terms() => partsLine([
    contract.itemName,
    if (contract.unitPrice > 0 && contract.quantity > 0) '${formatPlain(contract.unitPrice)} × ${formatPlain(contract.quantity)}' else if (contract.unitPrice > 0) formatPlain(contract.unitPrice),
  ]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final reportRefusal = project.tableLacking(contract.id, Permission.seeContractReports, words);
    return Card.outlined(
      key: ContractsScreen.nameKey(contract.id).card,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: contract.isOverrun ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColor.refusal.of(context))) : null,
      child: InkWell(
        key: ContractsScreen.nameKey(contract.id).body,
        onTap: reportRefusal.isEmpty ? () => context.push(_address, extra: project) : null,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      overflowSpacing: 4,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(contract.name, key: ContractsScreen.nameKey(contract.id), style: theme.textTheme.titleSmall),
                            Text(_terms(), key: ContractsScreen.termsKey(contract.id), style: theme.textTheme.bodySmall),
                            if (contract.notes.isNotEmpty) Text(contract.notes, key: ContractsScreen.contractNotesKey(contract.id), style: theme.textTheme.bodySmall),
                            if (reportRefusal.isNotEmpty) Text(reportRefusal, key: ContractsScreen.nameKey(contract.id).subtitle, style: theme.textTheme.bodySmall),
                          ],
                        ),
                        Chip(
                          key: ContractsScreen.standingKey(contract.id),
                          label: Text(words.text(contract.standingWordKey), key: ContractsScreen.standingKey(contract.id).label),
                          backgroundColor: contract.isOverrun ? AppColor.refusalSurface.of(context) : AppColor.mutedSurface.of(context),
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  rowMenu(ContractsScreen.menuKey(contract.id), [
                    rowMenuItem(ContractsScreen.editKey, words.contractsEdit, onAmend, reason: project.refusal(Permission.editContracts, words)),
                    if (contract.isActive)
                      rowMenuItem(ContractsScreen.disableKey, words.contractsDisable, () => showRefusalOf(context, contracts.disable(contract)), reason: project.refusal(Permission.disableContracts, words))
                    else
                      rowMenuItem(ContractsScreen.enableKey, words.contractsEnable, () => showRefusalOf(context, contracts.enable(contract)), reason: project.refusal(Permission.disableContracts, words)),
                    for (final kind in const [ReportFileKind.pdf, ReportFileKind.excel])
                      rowMenuItem(
                        ContractsScreen.fileKey(kind),
                        words.text(kind.wordKey),
                        () => handReportFile(context, files, _address, contract.name, kind),
                        reason: reportRefusal.isNotEmpty ? reportRefusal : project.lacking(Permission.downloadReports, words),
                      ),
                  ]),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        LabelledFigure(label: words.contractsValue, figure: contract.hasNoValue ? words.contractsValueNotSet : formatMoney(contract.value), figureKey: ContractsScreen.valueOfKey(contract.id)),
                        LabelledFigure(label: words.contractsPaid, figure: formatMoney(contract.paid), figureKey: ContractsScreen.paidKey(contract.id)),
                        LabelledFigure(label: words.contractsRemaining, figure: contract.hasNoValue ? '—' : formatMoney(contract.remaining), figureKey: ContractsScreen.remainingKey(contract.id), color: contract.isOverrun ? AppColor.refusal.of(context) : null),
                      ],
                    ),
                    if (contract.pending != 0) Text(_waitingLine(words), key: ContractsScreen.pendingKey(contract.id), style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      key: ContractsScreen.progressKey(contract.id),
                      value: contract.progress,
                      color: contract.isOverrun ? AppColor.refusal.of(context) : (contract.hasNoValue ? AppColor.outline.of(context) : null),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

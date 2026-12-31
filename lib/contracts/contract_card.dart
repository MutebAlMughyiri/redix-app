// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../projects/project.dart';
import '../reports/item_report_screen.dart';
import '../reports/report_files.dart';
import '../reports/report_file_kind.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../words/words.dart';
import 'contract.dart';
import 'contract_heading.dart';
import 'contract_progress.dart';
import 'contracts.dart';
import 'contracts_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final reportRefusal = project.lacking(Permission.seeContractReports, words);
    return Card.outlined(
      key: ContractsScreen.nameKey(contract.id).card,
      margin: const EdgeInsets.only(bottom: AppGap.small),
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
                  Expanded(child: ContractHeading(contract: contract, reportRefusal: reportRefusal)),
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
              const SizedBox(height: AppGap.small),
              Padding(padding: const EdgeInsetsDirectional.only(end: 12), child: ContractProgress(contract: contract)),
            ],
          ),
        ),
      ),
    );
  }
}

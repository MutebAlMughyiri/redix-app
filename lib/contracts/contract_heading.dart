// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'contract.dart';
import 'contracts_screen.dart';

/// The top of a contract's card (FR-07, AC-07.1): its name, its item and terms, its notes, why it opens nothing for whoever may not see its report (redix-api #208 R7),
/// and how it stands, as a chip, red once overrun.
class ContractHeading extends StatelessWidget {
  /// The heading of [contract], saying [reportRefusal] under its name while it is not empty.
  const ContractHeading({super.key, required this.contract, required this.reportRefusal});

  /// The contract it heads.
  final Contract contract;

  /// Why the signed-in user may not open the contract's report; empty while they may.
  final String reportRefusal;

  String _terms() => partsLine([
    contract.itemName,
    if (contract.unitPrice > 0 && contract.quantity > 0) '${formatMoney(contract.unitPrice)} × ${formatNumber(contract.quantity)}' else if (contract.unitPrice > 0) formatMoney(contract.unitPrice),
  ]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return OverflowBar(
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
    );
  }
}

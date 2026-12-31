// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../ui/app_color.dart';
import '../ui/app_gap.dart';
import '../ui/labelled_figure.dart';
import '../words/words.dart';
import 'contract.dart';
import 'contracts_screen.dart';

/// How far a contract is paid, on its card (FR-07, AC-07.1, AC-07.2): its value, paid and remaining, the remaining red once overrun and none while the value is
/// open; what waits for approval with what remains once it is approved (BR-10); and a bar of how much is paid.
class ContractProgress extends StatelessWidget {
  /// The figures of [contract].
  const ContractProgress({super.key, required this.contract});

  /// The contract whose figures it shows.
  final Contract contract;

  /// What waits for approval and, unless the value is open, what remains once it is approved: the figure Add entry works from.
  String _waitingLine(Words words) => partsLine([
    '${words.contractsPending} ${formatMoney(contract.pending)}',
    if (!contract.hasNoValue) '${formatMoney(contract.remainingAfterApproval)} ${words.contractsAfterApproval}',
  ]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            LabelledFigure(label: words.contractsValue, figure: contract.hasNoValue ? words.contractsValueNotSet : formatMoney(contract.value), figureKey: ContractsScreen.valueOfKey(contract.id)),
            LabelledFigure(label: words.contractsPaid, figure: formatMoney(contract.paid), figureKey: ContractsScreen.paidKey(contract.id)),
            LabelledFigure(label: words.contractsRemaining, figure: contract.hasNoValue ? '—' : formatMoney(contract.remaining), figureKey: ContractsScreen.remainingKey(contract.id), color: contract.isOverrun ? AppColor.refusal.of(context) : null),
          ],
        ),
        if (contract.pending != 0) Text(_waitingLine(words), key: ContractsScreen.pendingKey(contract.id), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppGap.small),
        LinearProgressIndicator(
          key: ContractsScreen.progressKey(contract.id),
          value: contract.progress,
          color: contract.isOverrun ? AppColor.refusal.of(context) : (contract.hasNoValue ? AppColor.outline.of(context) : null),
        ),
      ],
    );
  }
}

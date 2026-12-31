// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/number_format.dart';
import '../format/date_format.dart';
import '../ui/api_object_body.dart';
import '../words/words.dart';
import 'reconciliation.dart';
import 'difference_band.dart';
import '../ui/amount_line.dart';
import '../projects/project.dart';
import '../format/parts_line.dart';
import '../ui/app_gap.dart';

/// What the accounts should hold, what they really held, and the difference, red while it is not zero (BR-08).
class ReconciliationCard extends StatelessWidget {
  /// The card of [reconciliations] of [project], whose clock the last check's day is shown on.
  const ReconciliationCard({super.key, required this.reconciliations, required this.project});

  /// The surplus.
  static const surplusKey = Key('reconciliation.surplus');

  /// The total of the actual balances.
  static const actualTotalKey = Key('reconciliation.actualTotal');

  /// The difference.
  static const differenceKey = Key('reconciliation.difference');

  /// The line saying no check was done.
  static const neverKey = Key('reconciliation.never');

  /// The card.
  static const cardKey = Key('reconciliation.card');

  /// The line explaining a difference.
  static const differenceExplainKey = Key('reconciliation.differenceExplain');

  /// When the check was last done.
  static const lastUpdatedKey = Key('reconciliation.lastUpdated');

  /// What it shows.
  final Reconciliations reconciliations;

  /// The project the accounts are of, whose clock the last check's day is shown on (findings row 418).
  final Project project;

  Widget _line(BuildContext context, Key key, String label, double amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: amountLine(key, label, formatMoney(amount), amountStyle: Theme.of(context).textTheme.titleSmall),
  );

  Widget _difference(BuildContext context, ReconciliationFigures figures) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        DifferenceBand(label: words.reconciliationsDifference, difference: figures.difference, figureKey: differenceKey),
        if (figures.difference != 0) Text(words.reconciliationsDifferenceExplain, key: differenceExplainKey, style: theme.textTheme.bodySmall),
        Text(labelled(words.reconciliationsLastUpdated, formatDate(project.clockOf(figures.at))), key: lastUpdatedKey, style: theme.textTheme.bodySmall),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Card.outlined(
      key: cardKey,
      margin: const EdgeInsets.only(bottom: AppGap.medium),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ApiObjectBody(
          object: reconciliations,
          builder: (figures) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _line(context, surplusKey, words.reconciliationsSurplus, figures.surplus),
              if (figures.wasChecked) ...[
                _line(context, actualTotalKey, words.reconciliationsActualTotal, figures.actualTotal),
                _difference(context, figures),
              ] else
                Text(words.reconciliationsNever, key: neverKey),
            ],
          ),
        ),
      ),
    );
  }
}

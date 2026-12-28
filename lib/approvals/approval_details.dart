// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../ui/notice_box.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'approvals_screen.dart';
import 'pending_approval.dart';

/// What an entry waiting for approval shows Finance, in the API's order (AC-18.1): its item, supplier and kind, its own «قيد 312» then the date (AC-54.4,
/// redix-api #128), who entered it from which account, a notice when that account is short, its description and its amount.
class ApprovalDetails extends StatelessWidget {
  /// The details of [entry].
  const ApprovalDetails({super.key, required this.entry});

  /// The entry waiting.
  final PendingApproval entry;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(entry.title, key: ApprovalsScreen.itemKey(entry.id), style: theme.textTheme.titleSmall),
        if (entry.supplierName.isNotEmpty) Text(entry.supplierName, key: ApprovalsScreen.supplierKey(entry.id)),
        if (entry.kindWordKey.isNotEmpty) Text(words.text(entry.kindWordKey), key: ApprovalsScreen.kindKey(entry.id)),
        Text(partsLine([entry.numberIn(words), formatDate(entry.date)]), key: ApprovalsScreen.detailsKey(entry.id), style: small),
        Text(labelled(words.approvalsEnteredBy, partsLine([entry.authorName, entry.accountName])), key: ApprovalsScreen.enteredByKey(entry.id), style: small),
        if (entry.accountShortBy > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: NoticeBox(
              key: ApprovalsScreen.shortKey(entry.id),
              text: words.approvalsAccountShort.fill([entry.accountName, formatMoney(entry.accountBalance), formatMoney(entry.accountWaiting), formatMoney(entry.accountShortBy)]),
              textKey: ApprovalsScreen.shortKey(entry.id).label,
              style: small ?? const TextStyle(),
            ),
          ),
        if (entry.description.isNotEmpty) Text(entry.description, key: ApprovalsScreen.descriptionKey(entry.id), style: small),
        Text(formatMoney(entry.amount), key: ApprovalsScreen.amountKey(entry.id), style: theme.textTheme.titleMedium),
      ],
    );
  }
}

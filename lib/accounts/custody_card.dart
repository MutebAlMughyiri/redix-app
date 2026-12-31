// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/number_format.dart';
import '../home/home_screen.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'offered_accounts.dart';
import '../ui/app_color.dart';
import '../format/parts_line.dart';

/// What the signed-in user holds, on the project's home (AC-22.1): one card per account, and nothing for someone who holds none.
class CustodyCard extends StatelessWidget {
  /// The cards of the signed-in user's own accounts among [accounts].
  const CustodyCard({super.key, required this.accounts});

  /// The accounts the signed-in user's expense may be paid from, their own among them.
  final OfferedAccounts accounts;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: accounts,
    builder: (context, _) {
      final words = Words.of(context);
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final account in accounts.mine)
            Card.filled(
              key: HomeScreen.custodyKey(account.id),
              margin: const EdgeInsets.only(bottom: AppGap.medium),
              color: AppColor.activeSurface.of(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(partsLine([words.accountsMyCustody, account.name]), key: HomeScreen.custodyKey(account.id).title, style: theme.textTheme.bodySmall),
                    const SizedBox(height: AppGap.tiny),
                    Text(formatHeadlineMoney(account.balance, words), key: HomeScreen.custodyBalanceKey(account.id), style: theme.textTheme.headlineSmall),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

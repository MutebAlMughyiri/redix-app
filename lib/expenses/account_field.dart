// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../accounts/account.dart';
import '../api_list.dart';
import '../settings/payment_methods.dart';
import '../ui/part_keys.dart';
import '../ui/refusal_text.dart';
import '../words/words.dart';
import 'payment_choice.dart';

/// The account an entry moves money through, where a column holds it (redix-api #193). The accounts on offer are the table's to say: for an expense only what the signed-in
/// user may pay from (BRS open question 4), and of those only what the payment method chosen pays from (redix-app #109); none says so.
class AccountField extends StatelessWidget {
  /// The choice kept in [choice] under [label], among the active ones of [accounts] that its payment method of [paymentMethods] pays from, or none unless it [isRequired], calling
  /// [onChanged] after it changes, with [error] saying what is wrong.
  const AccountField({super.key, required this.choice, required this.label, required this.isRequired, required this.accounts, required this.paymentMethods, required this.error, required this.onChanged});

  /// What was chosen.
  final PaymentChoice choice;

  /// The column's name, marked when it must be given.
  final String label;

  /// Whether an account must be chosen.
  final bool isRequired;

  /// The accounts the entry may use.
  final ApiList<Account> accounts;

  /// The project's payment methods.
  final PaymentMethods paymentMethods;

  /// What is wrong with it; empty when nothing is.
  final String error;

  /// Called after the choice changes.
  final VoidCallback onChanged;

  /// The choice of the account [id]; that of none when it is empty.
  static Key accountKey(String id) => Key('payment.account.$id');

  /// The heading over the accounts.
  static const headingKey = Key('payment.accountHeading');

  /// What is wrong with it.
  static const errorKey = Key('payment.accountError');

  /// The line that says the user holds nothing to pay from.
  static const noAccountKey = Key('payment.noAccount');

  /// The line that says the payment method pays from no account the user may use (R8).
  static const noAccountForMethodKey = Key('payment.noAccountForMethod');

  Widget _option(String id, String name) => RadioListTile<String>(
    key: accountKey(id),
    contentPadding: EdgeInsets.zero,
    dense: true,
    value: id,
    title: Text(name, key: accountKey(id).title),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([accounts, paymentMethods]),
      builder: (context, _) {
        final offered = choice.offeredIn(accounts.all, paymentMethods.all);
        final holdsNone = accounts.message.isEmpty && !accounts.isLoading && accounts.all.every((account) => !account.isActive);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, key: headingKey, style: Theme.of(context).textTheme.titleSmall),
            if (holdsNone)
              Text(words.expensesNoAccount, key: noAccountKey)
            else if (offered.isEmpty && accounts.all.isNotEmpty)
              Text(words.expensesAccountNotOffered, key: noAccountForMethodKey),
            RadioGroup<String>(
              groupValue: choice.chosenAccountIn(offered, isRequired: isRequired),
              onChanged: (accountId) {
                choice.accountId = accountId ?? choice.accountId;
                onChanged();
              },
              child: Column(
                children: [
                  if (!isRequired) _option('', words.expensesNone),
                  for (final account in offered) _option(account.id, account.name),
                ],
              ),
            ),
            if (error.isNotEmpty) refusalText(context, error, errorKey),
          ],
        );
      },
    );
  }
}

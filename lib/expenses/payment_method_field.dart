// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../settings/payment_method.dart';
import '../settings/payment_methods.dart';
import '../ui/labelled_chips.dart';
import '../ui/refusal_text.dart';
import '../words/words.dart';
import 'payment_choice.dart';

/// How an entry was paid, where a column holds it (redix-api #193): the project's active payment methods, and none unless it must be given.
class PaymentMethodField extends StatelessWidget {
  /// The choice kept in [choice] under [label], among [paymentMethods], or none unless it [isRequired], calling [onChanged] after it changes, with [error] saying what is wrong.
  const PaymentMethodField({super.key, required this.choice, required this.label, required this.isRequired, required this.paymentMethods, required this.error, required this.onChanged});

  /// What was chosen.
  final PaymentChoice choice;

  /// The column's name, marked when it must be given.
  final String label;

  /// Whether a payment method must be chosen.
  final bool isRequired;

  /// The project's payment methods.
  final PaymentMethods paymentMethods;

  /// What is wrong with it; empty when nothing is.
  final String error;

  /// Called after the choice changes.
  final VoidCallback onChanged;

  /// The choice of the payment method [id]; that of none when it is empty.
  static Key paymentMethodKey(String id) => Key('payment.method.$id');

  /// The choice of the payment method.
  static const choiceKey = Key('payment.methodChoice');

  /// What is wrong with it.
  static const errorKey = Key('payment.methodError');

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: paymentMethods,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabelledChips(
            key: choiceKey,
            label: label,
            choices: [if (!isRequired) PaymentMethod.none(), ...paymentMethods.all.where((method) => method.isActive)],
            keyOf: (method) => paymentMethodKey(method.id),
            nameOf: (method) => method.id.isEmpty ? words.expensesNone : method.name,
            isChosen: (method) => choice.paymentMethodId == method.id,
            onChosen: (method) {
              choice.paymentMethodId = method.id;
              onChanged();
            },
          ),
          if (error.isNotEmpty) refusalText(context, error, errorKey),
        ],
      ),
    );
  }
}

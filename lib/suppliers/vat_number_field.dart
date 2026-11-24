// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/words.dart';
import 'suppliers_screen.dart';

/// Asks for a supplier's VAT number, which may stay empty (BR-16) and another supplier may hold too (the owner, 24 Nov 2026, redix-api #107 D1).
class VatNumberField extends StatelessWidget {
  /// The field typing into [controller].
  const VatNumberField({super.key, required this.controller});

  /// What was typed.
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return TextField(
      key: SuppliersScreen.vatNumberKey,
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: words.suppliersVatNumber),
    );
  }
}

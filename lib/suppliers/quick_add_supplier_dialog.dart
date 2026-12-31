// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../format/number_format.dart';
import '../projects/project.dart';
import '../ui/app_gap.dart';
import '../ui/change_dialog.dart';
import '../words/words.dart';
import 'supplier.dart';
import 'supplier_picker.dart';
import 'suppliers.dart';
import 'suppliers_screen.dart';
import 'vat_number_field.dart';

/// Asks for a missing supplier's name and VAT number, without leaving what is being entered (UC-019). A number another supplier holds names that supplier, and offers it instead.
class QuickAddSupplierDialog extends StatefulWidget {
  /// The dialog adding to [suppliers] of [project], starting from what the search held in [typed], and calling [onPicked] with the supplier to go on with.
  const QuickAddSupplierDialog({super.key, required this.project, required this.suppliers, required this.typed, required this.onPicked});

  /// The project the supplier joins.
  final Project project;

  /// The way to add it.
  final Suppliers suppliers;

  /// What the search held: digits start the VAT number, anything else the name.
  final String typed;

  /// Called with the supplier added, or the one offered instead.
  final ValueChanged<Supplier> onPicked;

  @override
  State<QuickAddSupplierDialog> createState() => _QuickAddSupplierDialogState();
}

class _QuickAddSupplierDialogState extends State<QuickAddSupplierDialog> {
  late final _typed = westernDigits(widget.typed.trim());
  late final _isNumber = RegExp(r'^\d+$').hasMatch(_typed);
  late final _name = TextEditingController(text: _isNumber ? '' : _typed);
  late final _vatNumber = TextEditingController(text: _isNumber ? _typed : '');

  @override
  void dispose() {
    _name.dispose();
    _vatNumber.dispose();
    super.dispose();
  }

  Future<String> _save() async {
    final answer = await widget.suppliers.add((name: _name.text, vatNumber: _vatNumber.text, mobile: ''));
    if (answer.refusal.isEmpty) {
      widget.onPicked(answer.added);
    }
    return answer.refusal;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: words.suppliersQuickAdd,
      saveLabel: words.suppliersAddAndPick,
      onSave: _save,
      children: [
        TextField(
          key: SuppliersScreen.supplierNameKey,
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: words.suppliersName),
        ),
        const SizedBox(height: AppGap.small),
        VatNumberField(controller: _vatNumber),
        if (!widget.project.may(Permission.approveSuppliers)) ...[
          const SizedBox(height: AppGap.small),
          Text(words.suppliersPendingHint, key: SupplierPicker.pendingHintKey, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

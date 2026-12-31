// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../auth/permission.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../words/words.dart';
import 'supplier.dart';
import 'supplier_dialog.dart';
import 'suppliers.dart';
import 'suppliers_screen.dart';
import '../ui/app_color.dart';
import '../ui/row_menu.dart';
import '../ui/app_gap.dart';

/// One supplier: its name, what the register says about it and a menu of what can be done to it, each entry gray without its own permission (redix-api #208 R12).
class SupplierRow extends StatelessWidget {
  /// The row of [supplier] in [project], changed through [suppliers].
  const SupplierRow({super.key, required this.project, required this.supplier, required this.suppliers});

  /// The project the supplier is in.
  final Project project;

  /// The supplier this row shows.
  final Supplier supplier;

  /// The way to change it.
  final Suppliers suppliers;


  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Card.outlined(
      key: SuppliersScreen.rowKey(supplier.id),
      margin: const EdgeInsets.only(bottom: AppGap.small),
      child: ListTile(
        key: SuppliersScreen.rowKey(supplier.id).body,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
        title: Text(
          supplier.name,
          key: SuppliersScreen.nameKey(supplier.id),
          style: AppColor.quiet.textUnless(context, supplier.isActive),
        ),
        subtitle: Text(supplier.detailsIn(words), key: SuppliersScreen.detailsKey(supplier.id)),
        trailing: rowMenu(SuppliersScreen.menuKey(supplier.id), [
          rowMenuItem(
            SuppliersScreen.editKey,
            words.suppliersEdit,
            () => showDialog<void>(context: context, builder: (_) => SupplierDialog(supplier: supplier, suppliers: suppliers)),
            reason: project.refusal(Permission.editSuppliers, words),
          ),
          if (supplier.isActive)
            rowMenuItem(SuppliersScreen.disableKey, words.suppliersDisable, () => showRefusalOf(context, suppliers.disable(supplier)), reason: project.refusal(Permission.disableSuppliers, words))
          else
            rowMenuItem(SuppliersScreen.enableKey, words.suppliersEnable, () => showRefusalOf(context, suppliers.enable(supplier)), reason: project.refusal(Permission.disableSuppliers, words)),
        ]),
      ),
    );
  }
}

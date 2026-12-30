// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/words.dart';
import 'supplier_picker.dart';
import 'supplier_search.dart';

/// The title over the suppliers the signed-in user used most, in the supplier picker (AC-43.1): only while the list leads with them, and nothing otherwise.
class MostUsedHeading extends StatelessWidget {
  /// The title over what [search] lists.
  const MostUsedHeading({super.key, required this.search});

  /// What the picker finds, which says whether it leads with what was used most.
  final SupplierSearch search;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: search,
    builder: (context, _) => search.leadsWithMostUsed
        ? Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(Words.of(context).suppliersMostUsed, key: SupplierPicker.mostUsedKey, style: Theme.of(context).textTheme.labelMedium),
            ),
          )
        : const SizedBox.shrink(),
  );
}

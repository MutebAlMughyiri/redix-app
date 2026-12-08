// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../words/words.dart';
import 'permission_ticks.dart';
import 'table_ticks.dart';

/// What a person will hold in a project, as New user ticks it (UC-007, redix-api #106) and a join request's approval does (redix-api #202 G2):
/// «يرى المشروع» always, the permissions ticked, and every table but those unticked. The one place both forms draw it.
class HoldingTicks extends StatelessWidget {
  /// The ticks, keyed [keyOf] under the heading keyed [headingKey], each changing [ticked] or [unseen] through [change].
  const HoldingTicks({super.key, required this.keyOf, required this.headingKey, required this.ticked, required this.unseen, required this.tables, required this.change});

  /// The key of each permission's tick, which each form names.
  final Key Function(Permission permission) keyOf;

  /// The key of the heading over the permissions.
  final Key headingKey;

  /// The permissions ticked, ReadProject always among them.
  final Set<Permission> ticked;

  /// The tables unticked.
  final Set<String> unseen;

  /// The project's tables.
  final ProjectTables tables;

  /// Applies a tick to [ticked] or [unseen] and draws the form again: the form's own setState.
  final void Function(VoidCallback tick) change;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.permissionsTitle, key: headingKey, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        PermissionTicks(
          keyOf: keyOf,
          holds: ticked.contains,
          onChangedOf: (permission) =>
              permission == Permission.readProject ? null : (isTicked) => change(() => isTicked ? ticked.add(permission) : ticked.remove(permission)),
        ),
        ListenableBuilder(
          listenable: tables,
          builder: (context, _) => TableTicks(
            heading: words.usersTables,
            hint: words.usersTablesHint,
            categories: tables.all,
            sees: (tableId) => !unseen.contains(tableId),
            onChangedOf: (tableIds) => (isTicked) => change(() => isTicked ? unseen.removeAll(tableIds) : unseen.addAll(tableIds)),
          ),
        ),
      ],
    );
  }
}

/// What [HoldingTicks] ticked, as the API reads it beside a role name: the [permissions] held and the [unseenTableIds] not seen (redix-api #106,
/// #202 G2). The one place New user and a join request's approval write it.
Map<String, Object> holdingBody(Set<Permission> permissions, Set<String> unseenTableIds) => {
  'permissions': [for (final permission in permissions) permission.name],
  'unseenTableIds': [...unseenTableIds],
};

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../words/words.dart';
import 'permission_tick.dart';

/// Every permission of a project as a tick, in the API's order, each group under its heading (Permission.groupWordKey): the two report ticks under التقارير. A partner is ticked
/// among the tables (redix-api #184). The one list the Permissions screen, صلاحياتي, the new-person form and Ask for permissions draw.
class PermissionTicks extends StatelessWidget {
  /// The ticks, each keyed [keyOf], ticked as [holds] says, changed through [onChangedOf]; a function that answers null leaves that tick read-only.
  /// Only the permissions [shows] keeps are drawn, every one unless a search narrows them (صلاحياتي, the owner, 12 Nov 2026).
  const PermissionTicks({
    super.key,
    required this.keyOf,
    required this.holds,
    required this.onChangedOf,
    this.shows = showsAll,
  });

  /// The key of each permission's tick, which each screen names.
  final Key Function(Permission permission) keyOf;

  /// Whether the permission is held.
  final bool Function(Permission permission) holds;

  /// What ticking the permission does; null where it cannot change.
  final ValueChanged<bool>? Function(Permission permission) onChangedOf;

  /// Whether the permission is drawn.
  final bool Function(Permission permission) shows;

  /// Every permission.
  static bool showsAll(Permission permission) => true;

  /// The heading over the two report ticks (redix-api #131).
  static const reportsGroupKey = Key('permissions.reportsGroup');

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final shown = Permission.inAProject.where(shows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (place, permission) in shown.indexed) ...[
          if (permission.groupWordKey.isNotEmpty && (place == 0 || shown[place - 1].groupWordKey != permission.groupWordKey))
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(words.text(permission.groupWordKey), key: Key(permission.groupWordKey), style: Theme.of(context).textTheme.titleSmall),
            ),
          PermissionTick(key: keyOf(permission), permission: permission, value: holds(permission), onChanged: onChangedOf(permission)),
        ],
      ],
    );
  }
}

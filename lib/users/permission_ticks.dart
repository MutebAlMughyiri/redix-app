// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../auth/permission_group.dart';
import '../words/words.dart';
import 'permission_tick.dart';

/// Every permission of a project as a tick, in the API's order, each of the sixteen groups under its feature's name (redix-api #208 R15). The one list the Permissions
/// screen, صلاحياتي, the new-person form and Ask for permissions draw.
class PermissionTicks extends StatelessWidget {
  /// The ticks, each keyed [keyOf], ticked as [holds] says, changed through [onChangedOf]; a function that answers null leaves that tick read-only.
  /// Only the permissions [shows] keeps are drawn, every one unless a search narrows them (صلاحياتي, the owner, 12 Nov 2026).
  const PermissionTicks({super.key, required this.keyOf, required this.holds, required this.onChangedOf, this.shows = showsAll});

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

  /// The heading over the ticks of [group] (redix-api #208 R15).
  static Key groupKey(PermissionGroup group) => Key(group.wordKey);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final shown = Permission.inAProject.where(shows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (place, permission) in shown.indexed) ...[
          if (place == 0 || shown[place - 1].group != permission.group)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(words.text(permission.group.wordKey), key: groupKey(permission.group), style: Theme.of(context).textTheme.titleSmall),
            ),
          PermissionTick(key: keyOf(permission), permission: permission, value: holds(permission), onChanged: onChangedOf(permission)),
        ],
      ],
    );
  }
}

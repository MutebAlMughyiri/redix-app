// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../config/app_config.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../auth/permission.dart';
import '../words/words.dart';
import 'permission_ticks.dart';
import 'table_ticks.dart';

/// What a person will hold in a project, as New user ticks it (UC-007, redix-api #106) and a join request's approval does (redix-api #202 G2):
/// «يرى المشروع» always, the permissions ticked, and every table but those unticked. The one place both forms draw it.
class HoldingTicks extends StatelessWidget {
  /// The ticks of [project], keyed [keyOf] under the heading keyed [headingKey], each changing [ticked] or [unseen] through [change]; a tick beyond what every member
  /// holds is gray without «منح الصلاحيات», a table without «تحديد الجداول» (redix-api #208 R1, R5).
  const HoldingTicks({
    super.key,
    required this.project,
    required this.keyOf,
    required this.headingKey,
    required this.ticked,
    required this.unseen,
    required this.tables,
    required this.change,
  });

  /// The project the person joins, whose ticks the signed-in user may or may not grant.
  final Project project;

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
    final granting = project.refusal(Permission.grantPermissions, words);
    final tickingTables = project.refusal(Permission.tickTables, words);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.permissionsTitle, key: headingKey, style: Theme.of(context).textTheme.titleMedium),
        if (granting.isNotEmpty) Text(granting, key: headingKey.subtitle, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppGap.small),
        PermissionTicks(
          keyOf: keyOf,
          holds: ticked.contains,
          onChangedOf: (permission) => permission == Permission.readProject || (granting.isNotEmpty && !config.everyMember.contains(permission))
              ? null
              : (isTicked) => change(() => isTicked ? ticked.add(permission) : ticked.remove(permission)),
        ),
        ListenableBuilder(
          listenable: tables,
          builder: (context, _) => TableTicks(
            heading: words.usersTables,
            hint: partsLine([words.usersTablesHint, tickingTables]),
            categories: tables.all,
            sees: (tableId) => !unseen.contains(tableId),
            onChangedOf: (tableIds) => tickingTables.isNotEmpty ? null : (isTicked) => change(() => isTicked ? unseen.removeAll(tableIds) : unseen.addAll(tableIds)),
          ),
        ),
      ],
    );
  }
}

/// What [HoldingTicks] ticked, as the API reads it beside a role name: the [permissions] held besides «قراءة المشروع», which joining gives, and the
/// [unseenTableIds] not seen (redix-api #106, #202 G2); a tick beyond the seven every member holds is refused without «منح الصلاحيات» (#208 D20). The one
/// place New user and a join request's approval write it.
Map<String, Object> holdingBody(Set<Permission> permissions, Set<String> unseenTableIds) => {
  'permissions': [for (final permission in permissions) if (permission != Permission.readProject) permission.name],
  'unseenTableIds': [...unseenTableIds],
};

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';

import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';
import '../ui/row_menu.dart';

/// One unit on More info: its name and a menu to rename or remove it, each choice gray without its permission (redix-api #208 R6), and for whoever deletes units
/// in the open project a swipe that removes it (redix-api #102).
class UnitRow extends StatelessWidget {
  /// The row of [unit] in [project], offering [onRename] and [onRemove], each gray without its own permission (redix-api #208 R6, R12).
  const UnitRow({super.key, required this.project, required this.unit, required this.onRename, required this.onRemove});

  /// The project the unit is in.
  final Project project;

  /// The unit this row shows.
  final Unit unit;

  /// Asks for its new name.
  final VoidCallback onRename;

  /// Removes it; answers an empty string once removed, otherwise the word key of the refusal, such as a unit in use.
  final Future<String> Function() onRemove;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return SwipeToRemove(
      rowKey: ProjectInfoScreen.unitRowKey(unit.id),
      mayRemove: project.mayChange(Permission.deleteUnits),
      onRemove: onRemove,
      child: ListTile(
      key: ProjectInfoScreen.unitRowKey(unit.id),
      dense: true,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
      title: Text(unit.name, key: ProjectInfoScreen.unitKey(unit.id)),
      trailing: rowMenu(ProjectInfoScreen.unitMenuKey(unit.id), [
        rowMenuItem(ProjectInfoScreen.renameUnitKey, words.projectsRenameUnit, onRename, reason: project.refusal(Permission.editUnits, words)),
        deleteMenuItem(context, ProjectInfoScreen.unitRowKey(unit.id), unit.name, onRemove, reason: project.refusal(Permission.deleteUnits, words)),
      ]),
      ),
    );
  }
}

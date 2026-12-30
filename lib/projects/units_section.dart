// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../ui/reasoned_button.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';
import 'unit_row.dart';

/// The project's units on More info, in order (redix-api #93 R1): their heading with Add unit, gray without addUnits, then a row for each, or a line saying there
/// are none yet.
class UnitsSection extends StatelessWidget {
  /// The units of [project], adding one through [onAdd], and renaming and removing one through [onRename] and [onRemove].
  const UnitsSection({super.key, required this.project, required this.onAdd, required this.onRename, required this.onRemove});

  /// The project whose units it lists.
  final Project project;

  /// Asks for a new unit's name.
  final VoidCallback onAdd;

  /// Asks for a unit's new name.
  final void Function(Unit unit) onRename;

  /// Removes a unit; answers an empty string once removed, otherwise the word key of the refusal, such as a unit in use.
  final Future<String> Function(Unit unit) onRemove;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(words.projectsUnits, key: ProjectInfoScreen.unitsKey, style: theme.textTheme.titleSmall),
            reasonedButton(TextButton.new, ProjectInfoScreen.addUnitKey, words.projectsAddUnit, onAdd, reason: project.refusal(Permission.addUnits, words)),
          ],
        ),
        if (project.units.isEmpty) Text(words.projectsNoUnits, key: ProjectInfoScreen.noUnitsKey, style: theme.textTheme.bodyMedium),
        for (final unit in project.units) UnitRow(project: project, unit: unit, onRename: () => onRename(unit), onRemove: () => onRemove(unit)),
      ],
    );
  }
}

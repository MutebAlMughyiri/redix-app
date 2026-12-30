// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';
import 'projects.dart';

/// «تفعيل البيع» on More info: whether the project sells, gray without editProject, saying why when touched and held (redix-api #229 D4, #208 R1).
class SellsSwitch extends StatelessWidget {
  /// The switch of [project], changed through [projects], gray while [reason] says why.
  const SellsSwitch({super.key, required this.project, required this.projects, required this.reason});

  /// The project whose selling it turns on and off.
  final Project project;

  /// The way to change it.
  final Projects projects;

  /// Why the signed-in user may not change it; empty while they may.
  final String reason;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Tooltip(
      message: reason,
      child: SwitchListTile(
        key: ProjectInfoScreen.sellsKey,
        contentPadding: EdgeInsets.zero,
        title: Text(words.projectsSells, key: ProjectInfoScreen.sellsKey.title),
        subtitle: Text(words.projectsSellsHint, key: ProjectInfoScreen.sellsKey.subtitle),
        value: project.sells,
        onChanged: reason.isEmpty ? (sells) => showRefusalOf(context, projects.sell(project, sells)) : null,
      ),
    );
  }
}

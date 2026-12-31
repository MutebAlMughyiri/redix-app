// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../words/words.dart';
import 'projects_screen.dart';

/// The project list's heading (UC-010): choose a project, and what the list holds.
class ProjectsHeading extends StatelessWidget {
  /// The heading.
  const ProjectsHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words.projectsChoose, key: ProjectsScreen.titleKey, style: theme.textTheme.headlineSmall),
          Text(words.projectsChooseHint, key: ProjectsScreen.hintKey, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

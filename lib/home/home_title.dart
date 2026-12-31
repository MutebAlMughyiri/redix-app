// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import 'home_screen.dart';

/// The home's title: the open project's name, and under it what the signed-in user is called in the project, when they are called anything (the owner, 9 Nov 2026).
class HomeTitle extends StatelessWidget {
  /// The title of [project].
  const HomeTitle({super.key, required this.project});

  /// The open project.
  final Project project;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(project.name, key: HomeScreen.titleKey),
      if (project.roleName.isNotEmpty) Text(project.roleName, key: HomeScreen.roleNameKey, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

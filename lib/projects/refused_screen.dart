// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../words/words.dart';
import 'project.dart';

/// What a project's screen shows when it is opened without the permission it asks, by a notification or a link: why, and nothing else (redix-api #208 R9, D15).
class RefusedScreen extends StatelessWidget {
  /// The screen of [project] saying the signed-in user lacks [permission].
  const RefusedScreen({super.key, required this.project, required this.permission});

  /// The project the refused screen is in.
  final Project project;

  /// The permission the refused screen asks.
  final Permission permission;

  /// The screen's route.
  static const path = '/projects/:projectId/refused/:permission';

  /// The screen's title: the project's name.
  static const titleKey = Key('refused.title');

  /// Why the screen was refused.
  static const reasonKey = Key('refused.reason');

  /// The route of this screen in the project [projectId], for [permission].
  static String pathOf(String projectId, Permission permission) => '/projects/$projectId/refused/${permission.name}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(project.name, key: titleKey)),
    body: Padding(padding: const EdgeInsets.all(16), child: Text(project.lacking(permission, Words.of(context)), key: reasonKey)),
  );
}

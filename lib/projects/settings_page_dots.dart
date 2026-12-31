// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../ui/app_color.dart';

/// The dots under the pages of Project settings (the owner, 11 Nov 2026): one for each page, the page shown a longer dot in the brand's color.
class SettingsPageDots extends StatelessWidget {
  /// The [count] dots of the project [projectId]'s settings, the page [shown] marked.
  const SettingsPageDots({super.key, required this.projectId, required this.count, required this.shown});

  /// The project whose settings they stand under.
  final String projectId;

  /// How many pages there are.
  final int count;

  /// The page shown, from 0.
  final int shown;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 6,
    children: [
      for (var index = 0; index < count; index++)
        AnimatedContainer(
          key: HomeScreen.settingsDotKey(projectId, index),
          duration: kThemeAnimationDuration,
          width: index == shown ? 16 : 6,
          height: 6,
          decoration: BoxDecoration(color: (index == shown ? AppColor.brand : AppColor.frame).of(context), borderRadius: BorderRadius.circular(3)),
        ),
    ],
  );
}

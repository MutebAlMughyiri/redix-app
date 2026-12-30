// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../format/parts_line.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';

/// Where the project's real estate is, on More info (redix-api #194): Open in maps once a map link is kept, which opens it in the phone's maps app or browser (R7),
/// or that none is yet, with a menu whose choice is gray without editProject (R6).
class LocationLine extends StatelessWidget {
  /// The location of [project], with a menu calling [onChange], gray while [reason] says why.
  const LocationLine({super.key, required this.project, required this.reason, required this.onChange});

  /// The project whose location it shows.
  final Project project;

  /// Why the signed-in user may not change the location; empty while they may.
  final String reason;

  /// Asks for the map link.
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(labelled(words.projectInfoLocation, ''), key: ProjectInfoScreen.locationKey, style: theme.textTheme.bodySmall),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: project.location.isEmpty
                ? Text(words.projectInfoNoLocation, key: ProjectInfoScreen.noLocationKey, style: theme.textTheme.bodySmall)
                : TextButton(
                    key: ProjectInfoScreen.openLocationKey,
                    onPressed: () => launchUrl(Uri.parse(project.location), mode: LaunchMode.externalApplication),
                    child: Text(words.projectInfoOpenLocation, key: ProjectInfoScreen.openLocationKey.label),
                  ),
          ),
        ),
        rowMenu(ProjectInfoScreen.locationMenuKey, [rowMenuItem(ProjectInfoScreen.changeLocationKey, words.projectInfoLocation, onChange, reason: reason)]),
      ],
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../ui/row_menu.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';
import 'time_zones.dart';

/// The project's time zone on More info, its city and its UTC offset (redix-app #107), with a menu whose choice is gray without editProject.
class TimeZoneLine extends StatelessWidget {
  /// The zone of [project], its city named from [timeZones], with a menu calling [onChange], gray while [reason] says why.
  const TimeZoneLine({super.key, required this.project, required this.timeZones, required this.reason, required this.onChange});

  /// The project whose zone it names.
  final Project project;

  /// The zones a project may be in, which name the zone's city once the API has answered.
  final TimeZones timeZones;

  /// Why the signed-in user may not change the zone; empty while they may.
  final String reason;

  /// Opens the sheet of the zones the API offers.
  final VoidCallback onChange;

  /// The word of [timeZone]'s city, its name until the list of zones has answered.
  String _cityOf(Words words, String timeZone) {
    final zone = timeZones.all.where((zone) => zone.name == timeZone);
    return zone.isEmpty ? timeZone : words.text(zone.first.wordKey);
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: timeZones,
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: Text(
              labelled(words.projectsTimeZone, '${_cityOf(words, project.timeZone)} (${utcOffsetText(project.utcOffsetMinutes)})'),
              key: ProjectInfoScreen.timeZoneKey,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          rowMenu(ProjectInfoScreen.timeZoneMenuKey, [rowMenuItem(ProjectInfoScreen.changeTimeZoneKey, words.projectsTimeZone, onChange, reason: reason)]),
        ],
      ),
    );
  }
}

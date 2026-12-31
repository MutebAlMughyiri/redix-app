// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../config/limit.dart';
import '../naming/naming.dart';

/// Whether [link] may be a project's location, as the API's LocateProject keeps it (redix-api #194 R9): empty, which clears it, or an https link
/// with no space of at most the longest the API keeps.
bool isMapLink(String link) => link.trim().isEmpty || (RegExp(r'^https://\S+$').hasMatch(link.trim()) && !config.isTooLong(link, Limit.projectLocation));

/// Why a project typed as [name], [description] and [units] cannot be started, as the API's newProject answers it (UC-004, UC-066, redix-api
/// #107 R2), so the form refuses before it sends: of the name, the description and the units, the last refusal found - invalidName, invalidDescription or unitNameTaken
/// for two units of one name -, as the API keeps the last. Empty when the project may be started.
String refusalOfProject(String name, String description, List<String> units) {
  var refusal = '';
  if (!isNamed(name)) {
    refusal = 'invalidName';
  } else if (config.isTooLong(description, Limit.projectDescription)) {
    refusal = 'invalidDescription';
  }
  final named = <String>{};
  for (final unit in units) {
    if (!isNamed(unit)) {
      refusal = 'invalidName';
    } else if (!named.add(unit.trim())) {
      refusal = 'unitNameTaken';
    }
  }
  return refusal;
}

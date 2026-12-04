// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../format/parts_line.dart';
import '../words/words.dart';
import 'named_list.dart';

/// One choice of a project's list: its id, which an entry keeps, its name, and whether an entry is still offered it.
class ListChoice {
  /// The choice the API describes in [json].
  ListChoice.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      isOffered = json['isOffered'] as bool;

  /// The choice's id: what an entry's value holds once it is chosen.
  final String id;

  /// The choice's name, as it was typed.
  final String name;

  /// False once stopped: entry no longer offers it, and what chose it keeps it (redix-api #193, D4).
  final bool isOffered;
}

/// A list (قائمة) of a project, as the API answers it, which a column may offer (redix-api #193, R9).
class ProjectList implements NamedRow {
  /// The list the API describes in [json].
  ProjectList.fromJson(Map<String, dynamic> json)
    : this._(json['id'] as String, json['name'] as String, [for (final choice in json['choices'] as List<dynamic>) ListChoice.fromJson(choice as Map<String, dynamic>)]);

  /// No list, until the project's are read.
  ProjectList.none() : this._('', '', const []);

  ProjectList._(this.id, this.name, this.choices);

  @override
  final String id;

  @override
  final String name;

  /// Its choices, in order.
  final List<ListChoice> choices;

  /// The same list holding [choices], for showing a new order at once.
  ProjectList withChoices(List<ListChoice> choices) => ProjectList._(id, name, choices);

  @override
  String lineIn(Words words) => partsLine([for (final choice in choices) choice.name]);
}

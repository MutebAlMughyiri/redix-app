// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../projects/project.dart';

/// A template a new project's tables come from (redix-api #111), as the API answers it: the default, everyone's, or one of the signed-in
/// user's own.
class Template {
  /// The template the API describes in [json].
  Template.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      isDefault = json['isDefault'] as bool,
      mayShape = json['mayShape'] as bool,
      categories = json['categories'] as int,
      items = json['items'] as int;

  /// The template's id, the id of its hidden project.
  final String id;

  /// The template's name.
  final String name;

  /// True for the default template, everyone's, which only opens (R8).
  final bool isDefault;

  /// Whether the signed-in user shapes its tables: its maker, or the admin for the default (Q5).
  final bool mayShape;

  /// How many active categories it holds.
  final int categories;

  /// How many active items it holds.
  final int items;

  /// The template as a project, which the structure's screens open (D2).
  Project get asProject => Project.template(id, name, mayShape: mayShape);
}

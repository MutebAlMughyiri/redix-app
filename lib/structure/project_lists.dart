// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'named_list.dart';
import 'project_list.dart';

/// The lists of a project with their choices, and the one way to change them (redix-api #193, R9).
class ProjectLists extends NamedList<ProjectList> {
  /// The lists of the project [projectId], seen through [session].
  ProjectLists(Session session, String projectId) : super(session, '/projects/$projectId/lists', 'lists', ProjectList.fromJson);

  /// The list [id]; none until the lists are read, or when the project has none of it.
  ProjectList byId(String id) => all.where((list) => list.id == id).firstOrNull ?? ProjectList.none();

  @override
  bool get startsWithChoices => true;

  /// Adds a choice named [name] at the end of [list].
  Future<String> addChoice(ProjectList list, String name) async => isNamed(name) ? await change('$path/${list.id}/choices', {'name': name}) : invalidName;

  /// Names [choice] of [list] [name].
  Future<String> renameChoice(ProjectList list, ListChoice choice, String name) async => isNamed(name) ? await _keep(list, choice, name, isOffered: choice.isOffered) : invalidName;

  /// Stops [choice] of [list], or offers it again when [isOffered] (D4).
  Future<String> offerChoice(ProjectList list, ListChoice choice, {required bool isOffered}) => _keep(list, choice, choice.name, isOffered: isOffered);

  Future<String> _keep(ProjectList list, ListChoice choice, String name, {required bool isOffered}) =>
      put('$path/${list.id}/choices/${choice.id}', {'name': name, 'isOffered': isOffered});

  /// Moves the choice of [list] at [from] to [to], which is its place among what an entry is offered.
  Future<String> moveChoice(ProjectList list, int from, int to) {
    final choices = moved(list.choices, from, to);
    return reorder('$path/${list.id}/choices/reorder', {'ids': [for (final choice in choices) choice.id]}, [
      for (final each in all) each.id == list.id ? each.withChoices(choices) : each,
    ]);
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'template.dart';

/// The templates the signed-in user starts projects from (redix-api #111): the default, then their own by name, and the one way to change them.
/// Each change returns an empty string once made, otherwise the word key of the refusal.
class Templates extends ApiList<Template> {
  /// The templates seen through [session].
  Templates(Session session) : super(session, '/templates', 'templates', Template.fromJson);

  /// The user's own templates, the default left out.
  List<Template> get mine => [for (final template in all) if (!template.isDefault) template];

  /// Makes a template named [name] from the default (R5); a name the naming rule refuses is refused here first, as the API refuses it.
  Future<String> add(String name) async => isNamed(name) ? await change('/templates', {'name': name}) : 'templates.invalidName';

  /// Saves the project [projectId]'s tables and columns as a template named [name], unlinked from it (Q2, R12).
  Future<String> saveAs(String projectId, String name) async =>
      isNamed(name) ? await change('/projects/$projectId/save-as-template', {'name': name}) : 'templates.invalidName';

  /// Names [template] [name].
  Future<String> rename(Template template, String name) async => isNamed(name) ? await put('/templates/${template.id}', {'name': name}) : 'templates.invalidName';

  /// Deletes [template]; refused templateInUse while a project waiting for approval starts from it (D5).
  Future<String> delete(Template template) => deleteAt('/templates/${template.id}');
}

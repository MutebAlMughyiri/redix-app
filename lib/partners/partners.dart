// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import 'partner.dart';

/// A project's partners (UC-016), and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class Partners extends ApiList<Partner> {
  /// The partners of the project [projectId], seen through [session].
  Partners(Session session, this.projectId) : super(session, '/projects/$projectId/partners', 'partners', Partner.fromJson);

  /// The project these partners belong to.
  final String projectId;

  /// Adds a partner named [name], as a table of the project's capital item (redix-api #109), whose own login is [userId], or who has none when that is empty.
  /// A name the naming rule refuses is refused here first (redix-api #107 R2).
  Future<String> add(String name, String userId) async =>
      isNamed(name) ? await change('/projects/$projectId/partners', {'name': name, if (userId.isNotEmpty) 'userId': userId}) : 'partners.invalidName';

  /// Deletes [partner] softly: they leave the lists and their movements stay in the books (redix-api #100).
  Future<String> delete(Partner partner) => deleteAt('/projects/$projectId/partners/${partner.id}');

  /// Names [partner] [name] and sets their own login: [userId], or none when that is empty.
  /// A name the naming rule refuses is refused here first (redix-api #107 R2).
  Future<String> edit(Partner partner, String name, String userId) async =>
      isNamed(name) ? await put('/projects/$projectId/partners/${partner.id}', {'name': name, if (userId.isNotEmpty) 'userId': userId}) : 'partners.invalidName';
}

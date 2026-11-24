// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/permission.dart';
import '../format/date_format.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import '../projects/project.dart';

/// A person in a project, as the API answers them. The rules live in the API; the app only draws what it is told.
class User {
  /// The user the API describes in [json].
  User.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      username = json['username'] as String,
      displayName = json['displayName'] as String,
      mobile = json['mobile'] as String,
      email = json['email'] as String,
      lastSeenAt = momentOf(json['lastSeenAt'] as String),
      isInactive = (json['projects'] as List<dynamic>).cast<Map<String, dynamic>>().any((line) => line['isInactive'] as bool),
      roleName = [for (final line in (json['projects'] as List<dynamic>).cast<Map<String, dynamic>>()) line['roleName'] as String? ?? ''].firstOrNull ?? '',
      _permissions = {
        for (final line in (json['projects'] as List<dynamic>).cast<Map<String, dynamic>>()) ...(line['permissions'] as List<dynamic>).cast<String>(),
      },
      _partnerIds = {
        for (final line in (json['projects'] as List<dynamic>).cast<Map<String, dynamic>>()) ...(line['partnerIds'] as List<dynamic>).cast<String>(),
      },
      _unseenTables = {
        for (final line in (json['projects'] as List<dynamic>).cast<Map<String, dynamic>>()) ...(line['unseenTables'] as List<dynamic>).cast<String>(),
      };

  /// The user's id.
  final String id;

  /// The name the user signs in with.
  final String username;

  /// The name as it shows on entries.
  final String displayName;

  /// The user's mobile; empty when none.
  final String mobile;

  /// Where a code reaches the user, which their manager typed and may change (redix-api #127, AC-07.8); empty while none is set.
  final String email;

  /// When they last signed in, on a phone or the web: their latest device's last sight; the API's "never" until they first do (redix-api #182).
  final DateTime lastSeenAt;

  /// Their last sign-in as the Users screen says it, «آخر دخول 23.11.2026 14:05», or that they have not signed in yet (redix-api #182).
  String lastSeenIn(Words words, Project project) => isNever(lastSeenAt) ? words.usersNeverSignedIn : words.usersLastSeen.fill([formatMoment(project.clockOf(lastSeenAt))]);

  /// True once made inactive in this project, which they then cannot open; their permissions and entries here stay (redix-api #126 D1).
  final bool isInactive;

  /// What they are called in this project (the owner, 9 Nov 2026); empty when nothing was typed.
  final String roleName;

  /// What they may do in this project, by the API's names.
  final Set<String> _permissions;

  /// The partners chosen for them in this project, whose capital they see with [Permission.seeChosenCapital] (redix-api #106).
  final Set<String> _partnerIds;

  /// The tables unticked for them in this project, whose entries they do not see (redix-api #106).
  final Set<String> _unseenTables;

  /// Whether the user holds [permission] in this project.
  bool holds(Permission permission) => _permissions.contains(permission.name);

  /// Whether the partner [partnerId] is chosen for the user in this project.
  bool sees(String partnerId) => _partnerIds.contains(partnerId);

  /// Whether the user sees the table [tableId] in this project: every one but those unticked for them (redix-api #106 D1).
  bool seesTable(String tableId) => !_unseenTables.contains(tableId);

  /// How many permissions the user holds in this project.
  int get permissionCount => _permissions.length;
}

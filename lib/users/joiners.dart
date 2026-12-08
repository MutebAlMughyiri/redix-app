// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/permission.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../format/date_format.dart';
import '../ui/reason_sheet.dart';
import 'person_rules.dart';

/// Someone asking to join a project by its UUID, as whoever manages its users sees them (UC-075, redix-api #202 R13): who, and when.
class Joiner {
  /// A request as the API sends it.
  Joiner.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      displayName = json['displayName'] as String,
      email = json['email'] as String,
      mobile = json['mobile'] as String,
      askedAt = momentOf(json['askedAt'] as String);

  /// No request: one decided meanwhile.
  Joiner.none() : id = '', displayName = '', email = '', mobile = '', askedAt = DateTime(1900);

  /// The request's id; empty for none.
  final String id;

  /// Their name.
  final String displayName;

  /// Their email.
  final String email;

  /// Their mobile; empty when they gave none.
  final String mobile;

  /// When they asked.
  final DateTime askedAt;

  /// True for none.
  bool get isNone => id.isEmpty;
}

/// The join requests waiting in a project, oldest first (D3), for whoever manages its users to approve, holding what they tick, or reject.
class Joiners extends ApiList<Joiner> {
  /// The requests of the project [projectId], read through [session].
  Joiners(Session session, this.projectId) : super(session, '/projects/$projectId/join-requests', 'permissionRequests', Joiner.fromJson);

  /// The project.
  final String projectId;

  /// The request [id] as last read; none when it no longer waits.
  Joiner byId(String id) => all.where((joiner) => joiner.id == id).firstOrNull ?? Joiner.none();

  /// Lets [joiner] in called [roleName], holding ReadProject and [permissions] and seeing every table but [unseenTableIds], as New user adds someone
  /// (D2, G2). Returns an empty string once done, otherwise the word key of the refusal, a role name the API would refuse refused here first.
  Future<String> approve(Joiner joiner, String roleName, Set<Permission> permissions, Set<String> unseenTableIds) async {
    final refusal = refusalOfRoleName(roleName);
    return refusal.isNotEmpty
        ? 'users.$refusal'
        : await change('/projects/$projectId/join-requests/${joiner.id}/approve', {
            'roleName': roleName,
            'permissions': [for (final permission in permissions) permission.name],
            'unseenTableIds': [...unseenTableIds],
          }, wordPrefix: 'users');
  }

  /// Refuses [joiner] for [reason] (D4); answers as [approve] does, a reason the API would refuse refused here first.
  Future<String> reject(Joiner joiner, String reason) async {
    final refusal = refusalOfReason(reason, Limit.permissionReason, 'permissionRequests');
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/join-requests/${joiner.id}/reject', {'reason': reason});
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../format/number_format.dart';
import '../auth/permission.dart';
import 'person_rules.dart';
import 'user.dart';

/// The people of one project, and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class Users extends ApiList<User> {
  /// The people of the project [projectId], seen through [session].
  Users(Session session, this.projectId) : super(session, '/projects/$projectId/users', 'users', User.fromJson);

  /// The project these people belong to.
  final String projectId;

  /// Adds the person who reads [email] to this project, made now when no account holds it (redix-api #190 D11), holding [permissions] and seeing every table but
  /// [unseenTableIds], a partner's among them (redix-api #106, #184), called [roleName] there; [displayName] and [mobile] are kept for a new person, neither required.
  /// What the API would refuse is refused here first, in its order: the role name, then the details and the email (redix-api #107 R2).
  Future<String> create(String email, String displayName, String roleName, String mobile, Set<Permission> permissions, Set<String> unseenTableIds) async {
    final refusal = email.trim().isEmpty ? 'users.emailRequired' : _firstOf([refusalOfRoleName(roleName), refusalOfDetails(displayName, mobile), refusalOfEmail(email)]);
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/users', {
        'email': email,
        'displayName': displayName,
        'roleName': roleName,
        'mobile': westernDigits(mobile),
        'permissions': [for (final permission in permissions) permission.name],
        'unseenTableIds': [...unseenTableIds],
      });
  }

  /// Changes what was changed of [user]: the name, mobile and email (redix-api #127, AC-55.1), which every project they are in shares, then what they are called in this project,
  /// [roleName] (the owner, 9 Nov 2026). A part left as it was is not sent, so a role name is never refused for a name nobody changed. Returns the first refusal.
  /// What the API would refuse of what changed is refused here first (redix-api #107 R2).
  Future<String> edit(User user, String displayName, String mobile, String email, String roleName) async {
    final detailsChanged = displayName.trim() != user.displayName || westernDigits(mobile).trim() != user.mobile || email.trim() != user.email;
    final wrong = _firstOf([if (detailsChanged) ...[refusalOfDetails(displayName, mobile), refusalOfEmail(email)], if (roleName.trim() != user.roleName) refusalOfRoleName(roleName)]);
    if (wrong.isNotEmpty) {
      return wrong;
    }
    final refusal = detailsChanged ? await put('/users/${user.id}', {'displayName': displayName, 'mobile': westernDigits(mobile), 'email': email}) : '';
    if (refusal.isNotEmpty || roleName.trim() == user.roleName) {
      return refusal;
    }
    return put('/projects/$projectId/users/${user.id}/role-name', {'roleName': roleName});
  }

  /// Makes [user] inactive in this project alone, a login shared with another project included: they keep their permissions and entries here, and cannot open it
  /// (redix-api #126 D1).
  Future<String> disable(User user) => change('/projects/$projectId/users/${user.id}/disable', {});

  /// Makes [user], inactive in this project, active in it again, with everything as before (redix-api #126 D1).
  Future<String> enable(User user) => change('/projects/$projectId/users/${user.id}/enable', {});

  /// Gives [user] the [permission] in this project.
  Future<String> give(User user, Permission permission) => change('/projects/$projectId/users/${user.id}/permissions/${permission.name}', {});

  /// Takes the [permission] in this project from [user]; taking [Permission.readProject] takes them out of it.
  Future<String> take(User user, Permission permission) => deleteAt('/projects/$projectId/users/${user.id}/permissions/${permission.name}');

  /// Ticks the tables [tableIds] for [user] when [sees], who then sees their entries, or unticks them (redix-api #106), all an item's in one
  /// request (findings row 280).
  Future<String> seeTables(User user, List<String> tableIds, bool sees) =>
      change('/projects/$projectId/users/${user.id}/tables', {'seen': sees, 'tableIds': tableIds});

  /// The word key of the first of [codes] that refuses, the API's code under the users' words; empty when none does.
  static String _firstOf(List<String> codes) => codes.where((code) => code.isNotEmpty).map((code) => 'users.$code').firstOrNull ?? '';
}

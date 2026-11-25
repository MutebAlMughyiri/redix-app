// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../format/parts_line.dart';
import '../partners/partners.dart';
import '../ui/api_list_body.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'permission_ticks.dart';
import 'table_ticks.dart';
import 'user.dart';
import 'users.dart';

/// What one person may do in one project: a tick for each permission, saved at once, the partners whose capital they see, and under «الجداول» the tables they see
/// (redix-api #106). Unticking See the project takes them out of it.
class UserPermissionsScreen extends StatefulWidget {
  /// The screen for the person [userId] among [users], choosing among the project's [partners] and ticking its [tables].
  const UserPermissionsScreen({super.key, required this.userId, required this.users, required this.partners, required this.tables, required this.projectName});

  /// The person.
  final String userId;

  /// The project's people, among them this one.
  final Users users;

  /// The project's partners, to choose whose capital this person sees.
  final Partners partners;

  /// The project's tables, to tick which this person sees.
  final ProjectTables tables;

  /// The project's name, for the title.
  final String projectName;

  /// The screen's route.
  static const path = '/projects/:projectId/users/:userId/permissions';

  /// What this screen does.
  static const hintKey = Key('userPermissions.hint');

  /// Whose permissions these are.
  static const nameKey = Key('userPermissions.name');

  /// The route of this screen for the person [userId] in the project [projectId].
  static String pathOf(String projectId, String userId) => '/projects/$projectId/users/$userId/permissions';

  /// The tick of [permission].
  static Key permissionKey(Permission permission) => Key('userPermissions.${permission.name}');

  @override
  State<UserPermissionsScreen> createState() => _UserPermissionsScreenState();
}

class _UserPermissionsScreenState extends State<UserPermissionsScreen> {
  @override
  void initState() {
    super.initState();
    widget.partners.loadOnOpen();
    widget.tables.loadOnOpen();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final users = widget.users;
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.permissionsTitle, subject: widget.projectName)),
      body: ListenableBuilder(
        listenable: Listenable.merge([users, widget.partners, widget.tables]),
        builder: (context, _) {
          final matching = users.all.where((user) => user.id == widget.userId);
          if (matching.isEmpty) {
            return const SizedBox.shrink();
          }
          final User user = matching.first;
          final ownPartner = widget.partners.all.where((partner) => partner.userId == user.id).firstOrNull?.id ?? '';
          final managesUsers = user.holds(Permission.manageUsers);
          // The tables the person sees whatever is ticked: every one while they manage the users, and the partner they sign in as (redix-api #184 D2, D3).
          bool alwaysSees(String tableId) => managesUsers || tableId == ownPartner;
          return RefreshIndicator(
            onRefresh: () => Future.wait([users.load(), widget.tables.load()]),
            child: ListView(
              physics: ApiListBody.physics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(user.displayName, key: UserPermissionsScreen.nameKey, style: theme.textTheme.titleMedium),
                Text(words.permissionsHint, key: UserPermissionsScreen.hintKey, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                PermissionTicks(
                  keyOf: UserPermissionsScreen.permissionKey,
                  holds: user.holds,
                  onChangedOf: (permission) => (ticked) => showRefusalOf(context, ticked ? users.give(user, permission) : users.take(user, permission)),
                ),
                TableTicks(
                  heading: words.usersTables,
                  hint: partsLine([
                    words.usersTablesHint,
                    if (managesUsers) words.permissionsManagerSeesEveryTable,
                    if (ownPartner.isNotEmpty) words.permissionsPartnerSeesOwnTable,
                  ]),
                  categories: widget.tables.all,
                  sees: user.seesTable,
                  onChangedOf: (tableIds) => tableIds.every(alwaysSees) ? null : (ticked) => showRefusalOf(context, users.seeTables(user, tableIds, ticked)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

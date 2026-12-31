// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/app_gap.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'permission_ticks.dart';
import 'table_ticks.dart';
import 'user.dart';
import 'users.dart';

/// What one person may do in one project: a tick for each permission, saved at once, and under «الجداول» the tables they see (redix-api #106). Unticking See the project takes them out of it.
class UserPermissionsScreen extends StatefulWidget {
  /// The screen for the person [userId] among [users] of [project], ticking its [tables]; each tick gray for whoever may not change it (redix-api #208 R1).
  const UserPermissionsScreen({super.key, required this.userId, required this.users, required this.tables, required this.project});

  /// The person.
  final String userId;

  /// The project's people, among them this one.
  final Users users;

  /// The project's tables, to tick which this person sees.
  final ProjectTables tables;

  /// The project, named in the title, whose permissions the signed-in user ticks.
  final Project project;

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
    widget.tables.loadOnOpen();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final users = widget.users;
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.permissionsTitle, subject: widget.project.name)),
      body: ListenableBuilder(
        listenable: Listenable.merge([users, widget.tables]),
        builder: (context, _) {
          final matching = users.all.where((user) => user.id == widget.userId);
          if (matching.isEmpty) {
            return const SizedBox.shrink();
          }
          final User user = matching.first;
          // Whoever ticks the tables sees every table, whatever is ticked (redix-api #184 D2, #208 D6).
          final ticksTables = user.holds(Permission.tickTables);
          final granting = widget.project.refusal(Permission.grantPermissions, words);
          final tickingTables = widget.project.refusal(Permission.tickTables, words);
          return RefreshIndicator(
            onRefresh: () => Future.wait([users.load(), widget.tables.load()]),
            child: ListView(
              physics: ApiListBody.physics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(user.displayName, key: UserPermissionsScreen.nameKey, style: theme.textTheme.titleMedium),
                Text(partsLine([words.permissionsHint, granting, widget.project.refusal(Permission.removeUsers, words)]), key: UserPermissionsScreen.hintKey, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppGap.medium),
                PermissionTicks(
                  keyOf: UserPermissionsScreen.permissionKey,
                  holds: user.holds,
                  onChangedOf: (permission) => widget.project.refusal(permission.takeAsks, words).isNotEmpty
                      ? null
                      : (ticked) => showRefusalOf(context, ticked ? users.give(user, permission) : users.take(user, permission)),
                ),
                TableTicks(
                  heading: words.usersTables,
                  hint: partsLine([words.usersTablesHint, if (ticksTables) words.permissionsManagerSeesEveryTable, tickingTables]),
                  categories: widget.tables.all,
                  sees: user.seesTable,
                  onChangedOf: (tableIds) => ticksTables || tickingTables.isNotEmpty ? null : (ticked) => showRefusalOf(context, users.seeTables(user, tableIds, ticked)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/session.dart';
import '../home/home_screen.dart';
import '../notifications/notifications.dart';
import '../notifications/notifications_bell.dart';
import '../settings/shared_settings_screen.dart';
import '../ui/act_once.dart';
import '../ui/api_list_body.dart';
import '../ui/bottom_button.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'default_project_toggle.dart';
import 'join_project_screen.dart';
import 'join_requests.dart';
import 'new_project_screen.dart';
import 'project_choice.dart';
import 'projects.dart';

/// The project list, the first screen after sign-in (UC-010, FR-37): the projects the user has access to, one to open, and the default project; under
/// them the user's requests to join others, waiting or rejected (UC-075, redix-api #202 D4).
class ProjectsScreen extends StatefulWidget {
  /// The screen, showing [projects] and [joins] to the user signed in through [session].
  const ProjectsScreen({super.key, required this.projects, required this.joins, required this.session, required this.notifications});

  /// What the user was told.
  final Notifications notifications;

  /// The projects this screen shows.
  final Projects projects;

  /// The user's requests to join a project.
  final JoinRequests joins;

  /// The session that holds the default project.
  final Session session;

  /// The screen's route.
  static const path = '/';

  /// The heading.
  static const titleKey = Key('projects.title');

  /// What the list holds.
  static const hintKey = Key('projects.hint');

  /// The button that opens Settings.
  static const sharedSettingsKey = Key('projects.sharedSettings');

  /// The button that opens the form to register a project.
  static const newProjectKey = Key('projects.new');

  /// The button beside it that opens Access existing project (R3).
  static const joinKey = Key('projects.join');

  /// The row of the user's join request [id]: its title says where it stands, its subtitle the UUID typed.
  static Key joinRequestKey(String id) => Key('projects.joinRequest.$id');

  /// The button that withdraws the waiting join request [id].
  static Key withdrawKey(String id) => Key('projects.joinRequest.$id.withdraw');

  /// The button that dismisses the rejected join request [id].
  static Key dismissKey(String id) => Key('projects.joinRequest.$id.dismiss');

  /// The card of the project [id].
  static Key cardKey(String id) => Key('projects.card.$id');

  /// The name of the project [id].
  static Key nameKey(String id) => Key('projects.name.$id');

  /// The units of the project [id], that it is read-only, or that the signed-in user is inactive in it (redix-api #126 D2).
  static Key detailsKey(String id) => Key('projects.details.$id');

  /// The status of the project [id].
  static Key statusKey(String id) => Key('projects.status.$id');

  /// Why the admin refused the project [id].
  static Key reasonKey(String id) => Key('projects.reason.$id');

  /// The star that marks the project [id] as the default.
  static Key starKey(String id) => Key('projects.star.$id');

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  void initState() {
    super.initState();
    widget.projects.loadOnOpen();
    widget.joins.loadOnOpen();
  }

  /// The row of [request]: waiting, or rejected and why, over the UUID typed and no project's name, with Withdraw or Dismiss (D4).
  Widget _joinRow(Words words, JoinRequest request) {
    final key = ProjectsScreen.joinRequestKey(request.id);
    final (stands, removeKey, removeWord) = request.isWaiting
        ? (words.projectsJoinWaiting, ProjectsScreen.withdrawKey(request.id), words.projectsJoinWithdraw)
        : (words.projectsJoinRejected.fill([request.rejectionReason]), ProjectsScreen.dismissKey(request.id), words.projectsJoinDismiss);
    return ListTile(
      key: key,
      title: Text(stands, key: key.title),
      subtitle: Text(request.projectId, key: key.subtitle, textDirection: TextDirection.ltr),
      trailing: ActOnce(
        builder: (once) => TextButton(key: removeKey, onPressed: once(() => showRefusalOf(context, widget.joins.remove(request))), child: Text(removeWord, key: removeKey.label)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    final session = widget.session;
    return Scaffold(
      appBar: AppBar(
        actions: [
          NotificationsBell(notifications: widget.notifications),
          IconButton(
            key: ProjectsScreen.sharedSettingsKey,
            icon: Icon(Icons.settings_outlined, key: ProjectsScreen.sharedSettingsKey.icon),
            tooltip: words.sharedSettingsTitle,
            onPressed: () => context.push(SharedSettingsScreen.path),
          ),
        ],
      ),
      bottomNavigationBar: BottomButton.add(
        buttonKey: ProjectsScreen.newProjectKey,
        label: words.projectsNew,
        onPressed: () => context.push(NewProjectScreen.path),
        second: BottomAction(key: ProjectsScreen.joinKey, label: words.projectsJoin, onPressed: () => context.push(JoinProjectScreen.path)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(words.projectsChoose, key: ProjectsScreen.titleKey, style: theme.textTheme.headlineSmall),
                Text(words.projectsChooseHint, key: ProjectsScreen.hintKey, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) => ApiListBody(
                list: widget.projects,
                emptyText: words.projectsEmpty,
                alsoRefresh: widget.joins.load,
                itemBuilder: (project) => ProjectChoice(
                  project: project,
                  isDefault: session.defaultProjectId == project.id,
                  onOpen: () => context.canPop() ? context.go(HomeScreen.pathOf(project.id)) : context.push(HomeScreen.pathOf(project.id)),
                  onStar: () => toggleDefaultProject(context, session, project),
                ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: widget.joins,
            builder: (context, _) => Column(children: [for (final request in widget.joins.all) _joinRow(words, request)]),
          ),
        ],
      ),
    );
  }
}

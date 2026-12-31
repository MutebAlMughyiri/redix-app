// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:go_router/go_router.dart';

import '../attachments/phone_files.dart';
import '../auth/permission.dart';
import '../auth/session.dart';
import '../config/local_config.dart';
import '../documents/documents_screen.dart';
import '../join_requests/join_project_screen.dart';
import '../join_requests/join_requests.dart';
import '../project_files/project_file_refusal.dart';
import '../project_files/project_file_refusals_screen.dart';
import '../reports/report_files.dart';
import '../route_parts.dart';
import '../settings/email_choices.dart';
import '../settings/shared_settings_screen.dart';
import '../words/app_language.dart';
import 'new_project_screen.dart';
import 'project_cache.dart';
import 'project_info_screen.dart';
import 'projects.dart';
import 'refused_screen.dart';
import 'registered_projects.dart';
import 'registered_projects_screen.dart';
import 'time_zones.dart';

/// A project's own screens' routes: the shared settings, its information and documents, opening, joining or registering one, a project file's refusals,
/// and the page saying why a project's screen cannot open (redix-api #208 R9).
class ProjectRoutes {
  /// The routes of the projects in [projects], read and changed as [session], shown in [language] with this phone's choices in [localConfig], each
  /// project's owners in [cache], its files reached through [capture] and kept through [reportFiles], and the requests to join one in [joinRequests].
  ProjectRoutes({required this._session, required this._language, required this._localConfig, required this._capture, required this._projects, required this._cache, required this._reportFiles, required this._joinRequests});

  final Session _session;
  final AppLanguage _language;
  final LocalConfig _localConfig;
  final PhoneFiles _capture;
  final Projects _projects;
  final ProjectCache _cache;
  final ReportFiles _reportFiles;
  final JoinRequests _joinRequests;
  late final _timeZones = TimeZones(_session);
  late final _registered = RegisteredProjects(_session);
  late final _emailChoices = EmailChoices(_session);

  /// Every project route: opening and joining one among them, whose addresses the router must meet before the home's pattern takes them.
  List<GoRoute> get routes => [
    GoRoute(
      path: SharedSettingsScreen.path,
      builder: (context, state) => SharedSettingsScreen(
        session: _session,
        projects: _projects,
        project: state.projectIn(_projects),
        language: _language,
        localConfig: _localConfig,
        emailChoices: _emailChoices,
      ),
    ),
    GoRoute(path: ProjectInfoScreen.path, builder: (context, state) => ProjectInfoScreen(project: state.projectIn(_projects), projects: _projects, timeZones: _timeZones, capture: _capture, files: _reportFiles)),
    GoRoute(path: NewProjectScreen.path, builder: (context, state) => NewProjectScreen(projects: _projects)),
    GoRoute(path: JoinProjectScreen.path, builder: (context, state) => JoinProjectScreen(joins: _joinRequests)),
    GoRoute(
      path: ProjectFileRefusalsScreen.path,
      builder: (context, state) => ProjectFileRefusalsScreen(
        projectName: _projects.byId(state.projectId).name,
        refusals: switch (state.extra) {
          final List<ProjectFileRefusal> refusals => refusals,
          _ => const [],
        },
      ),
    ),
    GoRoute(
      path: RefusedScreen.path,
      builder: (context, state) => RefusedScreen(project: state.projectIn(_projects), permission: Permission.named([state.part('permission')]).firstOrNull ?? Permission.readProject),
    ),
    GoRoute(path: RegisteredProjectsScreen.path, builder: (context, state) => RegisteredProjectsScreen(projects: _registered)),
    GoRoute(
      path: DocumentsScreen.path,
      builder: (context, state) => DocumentsScreen(
        project: state.projectIn(_projects),
        documents: _cache.documentsOf(state.projectId),
        capture: _capture,
        files: _reportFiles,
      ),
    ),
  ];
}

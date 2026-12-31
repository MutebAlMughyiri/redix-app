// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api.dart';
import '../api/api_list.dart';
import '../api/api_object.dart';
import '../attachments/picked_file.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../config/limit.dart';
import '../naming/naming.dart';
import '../words/word_getters.g.dart';
import 'project.dart';
import 'project_rules.dart';
import '../project_files/project_file_import.dart';
import '../project_files/project_file_refusal.dart';
import '../format/date_format.dart';
import '../project_files/project_archive.dart';

/// What loading a project file came to (UC-071): the word key of its refusal under `projects.loadFile`, empty once answered; what the file brings, or brought; and every
/// refusal it listed, a row's or a part's, in the order the API found them (AC-57.5, D14).
typedef ProjectFileAnswer = ({String refusal, ProjectFileImport brings, List<ProjectFileRefusal> refusals});

/// What retrieving an archive, or its preview, came to (UC-073): the word key of its refusal under `projects.retrieve`, empty once answered, and what the API said
/// of it (AC-58.2).
typedef RetrievalAnswer = ({String refusal, ArchiveRetrieval retrieval});

/// The projects (UC-006), and the one way to change them.
class Projects extends ApiList<Project> {
  /// The projects of the user signed in through [session], read again after each renewal of it, so one they were made inactive in shows so soon
  /// (redix-api #126 R6).
  Projects(Session session) : super(session, '/projects', 'projects', Project.fromJson) {
    readAgainOnRenewal();
  }

  /// [project] as the list holds it now, or [project] itself when the list does not hold it.
  Project latest(Project project) => all.firstWhere((each) => each.id == project.id, orElse: () => project);

  /// Creates a project with its [units] and [description], all or nothing. Returns an empty string once created, otherwise the word key of the refusal, what the API's project rule would refuse refused here first (redix-api #107 R2).
  Future<String> create(String name, DateTime startDate, List<String> units, String description) async {
    final refusal = refusalOfProject(name, description, units);
    return refusal.isNotEmpty
        ? 'projects.$refusal'
        : await change('/projects', {
            'name': name,
            'startDate': apiDate(startDate),
            'units': units,
            'description': description,
          });
  }

  /// Names [project] [name]. Returns an empty string once named, otherwise the word key of the refusal, a name the naming rule refuses refused here first.
  Future<String> rename(Project project, String name) async => isNamed(name) ? await put('/projects/${project.id}', {'name': name}) : WordKey.projectsInvalidName;

  /// Keeps [description] as what [project] is; empty clears it. Returns an empty string once kept, otherwise the word key of the refusal, one longer than a project
  /// keeps refused here first.
  Future<String> describe(Project project, String description) async =>
      config.isTooLong(description, Limit.projectDescription) ? WordKey.projectsInvalidDescription : await put('/projects/${project.id}/description', {'description': description});

  /// Keeps [link] as where [project]'s real estate is; empty clears it (redix-api #194). Returns an empty string once kept, otherwise the word key of the
  /// refusal, a link the API would refuse refused here first.
  Future<String> locate(Project project, String link) async =>
      isMapLink(link) ? await put('/projects/${project.id}/location', {'location': link}) : WordKey.projectsInvalidLocation;

  /// Turns «تفعيل البيع» of [project] to [sells], which shows or hides «البيع والربح» on its home and changes no figure (redix-api #229 D4). Returns an empty string once
  /// kept, otherwise the word key of the refusal.
  Future<String> sell(Project project, bool sells) => put('/projects/${project.id}/sales', {'sells': sells});

  /// Puts [project] in the zone [timeZone], one the API offers (redix-app #107). Returns an empty string once put, otherwise the word key of the refusal.
  Future<String> setTimeZone(Project project, String timeZone) => put('/projects/${project.id}/time-zone', {'timeZone': timeZone});

  /// Names the [unit] of [project] [name]. Returns an empty string once named, otherwise the word key of the refusal, a name the naming rule refuses refused here first;
  /// one another unit holds only the API knows.
  Future<String> renameUnit(Project project, Unit unit, String name) async => isNamed(name) ? await put('/projects/${project.id}/units/${unit.id}', {'name': name}) : WordKey.projectsInvalidName;

  /// Deletes the [unit] of [project], which nothing may use. Returns an empty string once deleted, otherwise the word key of the refusal.
  Future<String> deleteUnit(Project project, Unit unit) => deleteAt('/projects/${project.id}/units/${unit.id}');

  /// Adds a unit named [name] to [project]. Returns an empty string once added, otherwise the word key of the refusal, a name the naming rule refuses refused here first;
  /// one another unit holds only the API knows.
  Future<String> addUnit(Project project, String name) async => isNamed(name) ? await change('/projects/${project.id}/units', {'name': name}) : WordKey.projectsInvalidName;

  /// Closes [project], which is read-only from then on. Returns an empty string once closed, otherwise the word key of the refusal.
  Future<String> close(Project project) => change('/projects/${project.id}/close', {});

  /// Asks what importing the project file [file] into [project] would bring, saving nothing (UC-071, redix-api #193 R13), and answers what it came to.
  Future<ProjectFileAnswer> previewImport(Project project, PickedFile file) => _loaded(sendFileAnswered('/projects/${project.id}/project-file?preview=true', file.name, file.bytes, wordPrefix: 'projects.loadFile'));

  /// Imports the project file [file] into [project] (UC-071, FR-57), sent as every file is so it waits as long as a file may (UC-070); answers as [previewImport] does.
  Future<ProjectFileAnswer> importFile(Project project, PickedFile file) => _loaded(sendFileAnswered('/projects/${project.id}/project-file', file.name, file.bytes, wordPrefix: 'projects.loadFile'));

  Future<ProjectFileAnswer> _loaded(Future<ChangeAnswer> sending) async {
    final answer = await sending;
    return (
      refusal: answer.refusal,
      brings: ProjectFileImport.fromJson(answer.body),
      refusals: [for (final row in answer.body.list('rows')) ProjectFileRefusal.fromJson(row as Map<String, dynamic>)],
    );
  }

  /// Asks what retrieving the archive [file] over [project] would do, saving nothing (UC-073 AC-58.2), and answers what it came to.
  Future<RetrievalAnswer> previewRetrieve(Project project, PickedFile file) => _retrieved(sendFileAnswered('/projects/${project.id}/retrieve?preview=true', file.name, file.bytes, wordPrefix: WordKey.projectsRetrieve));

  /// Retrieves the archive [file] over [project] (UC-073 AC-58.3), sent as every file is, and reads the projects again; answers as [previewRetrieve] does.
  Future<RetrievalAnswer> retrieve(Project project, PickedFile file) => _retrieved(sendFileAnswered('/projects/${project.id}/retrieve', file.name, file.bytes, wordPrefix: WordKey.projectsRetrieve));

  Future<RetrievalAnswer> _retrieved(Future<ChangeAnswer> sending) async {
    final answer = await sending;
    return (refusal: answer.refusal, retrieval: ArchiveRetrieval.fromJson(answer.body));
  }

  /// The project [id] as last read; none when the list does not hold it (findings row 167).
  Project byId(String id) => all.where((project) => project.id == id).firstOrNull ?? Project.none();
}

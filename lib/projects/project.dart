// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/permission.dart';
import '../auth/server_clock.dart';
import '../words/word_getters.g.dart';

/// Where a project stands, as the API says it (FR-04), each knowing its word so no reader needs to tell them apart.
enum ProjectStatus {
  /// Entries are recorded and approved.
  active('projects.active'),

  /// Closed: read-only, with its reports still available (AC-04.1).
  finished('projects.finished'),

  /// Registered, and waiting for the admin; nothing can be done in it yet (BR-34).
  pendingApproval('projects.pending'),

  /// Refused by the admin, saying why; nothing can be done in it (BR-34).
  rejected('projects.rejected');

  const ProjectStatus(this.wordKey);

  /// The key of the word that names this status.
  final String wordKey;
}

/// A unit of a project, such as الفلة الغربية.
class Unit {
  /// The unit the API describes in [json].
  Unit.fromJson(Map<String, dynamic> json) : id = json['id'] as String, name = json['name'] as String;

  /// The unit's id.
  final String id;

  /// The unit's name, as it was typed.
  final String name;
}

/// A project as the API answers it. The rules live in the API; the app only draws what it is told.
class Project {
  /// The project the API describes in [json].
  Project.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      startDate = DateTime.parse(json['startDate'] as String),
      status = ProjectStatus.values.byName(json['status'] as String),
      rejectionReason = json['rejectionReason'] as String,
      description = json['description'] as String,
      location = json['location'] as String,
      roleName = json['roleName'] as String,
      isInactive = json['isInactive'] as bool,
      units = [for (final unit in json['units'] as List<dynamic>) Unit.fromJson(unit as Map<String, dynamic>)],
      timeZone = json['timeZone'] as String,
      utcOffsetMinutes = json['utcOffsetMinutes'] as int,
      capitalItemId = json['capitalItemId'] as String,
      distributionsItemId = json['distributionsItemId'] as String,
      salesItemId = json['salesItemId'] as String,
      sells = json['sells'] as bool,
      _permissions = {...(json['permissions'] as List<dynamic>).cast<String>()},
      _unseenTables = {...(json['unseenTables'] as List<dynamic>).cast<String>()};

  /// No project: what Settings holds when it is opened from the project list, where the signed-in user may do nothing to a project.
  Project.none() : id = '', name = '', startDate = DateTime.utc(1970), status = ProjectStatus.active, rejectionReason = '', description = '', location = '', roleName = '', isInactive = false, units = const [], timeZone = '', utcOffsetMinutes = 0, capitalItemId = '', distributionsItemId = '', salesItemId = '', sells = false, _permissions = const {}, _unseenTables = const {};

  /// Its built-in رأس المال, توزيعات الأرباح and المبيعات, which Project settings' three buttons open (redix-api #226 A2, #229 D1).
  final String capitalItemId, distributionsItemId, salesItemId;

  /// Whether its summary shows «البيع والربح», «تفعيل البيع» (redix-api #229 D4); it changes no figure.
  final bool sells;

  /// The time zone the project is in, its IANA name: its entries' today is counted there.
  final String timeZone;

  /// How far its zone was ahead of UTC when the API answered, in minutes.
  final int utcOffsetMinutes;

  /// The project's today: the server's clock in the project's zone, the same online and offline (redix-app #107, BR-12).
  DateTime todayBy(ServerClock clock) {
    final local = clockOf(clock.now());
    return DateTime(local.year, local.month, local.day);
  }

  /// [moment] as the project's clock reads it, its day and hour in the project's zone: every time the app shows - a history line, a file, «وقت الإدخال», a report,
  /// a last login - is shown so, as the web shows it (findings row 418). The day and hour are read off it; it is no moment to compare.
  DateTime clockOf(DateTime moment) => moment.toUtc().add(Duration(minutes: utcOffsetMinutes));

  /// True for no project.
  bool get isNone => id.isEmpty;

  /// The project's id.
  final String id;

  /// The project's name, as it was typed.
  final String name;

  /// The day the project started.
  final DateTime startDate;

  /// Where it stands.
  final ProjectStatus status;

  /// Why the admin refused it; empty otherwise.
  final String rejectionReason;

  /// What the project is, as its manager wrote it; empty for none (redix-api 93).
  final String description;

  /// Where the project's real estate is: one https map link its manager pasted; empty for none (redix-api #194).
  final String location;

  /// What the signed-in user is called in this project, typed by whoever holds nameRoles (the owner, 9 Nov 2026; redix-api #208 D20); empty when nothing was typed.
  final String roleName;

  /// True once a manager made the signed-in user inactive in this project: he keeps his place, permissions and entries there, and cannot open it (redix-api #126 D1).
  final bool isInactive;

  /// The project's units, in order.
  final List<Unit> units;

  final Set<String> _permissions;

  /// The tables unticked for the signed-in user here, whose entries they do not see (redix-api #106); empty for one kept on the phone before.
  final Set<String> _unseenTables;

  /// Whether the signed-in user holds [permission] in this project.
  bool may(Permission permission) => _permissions.contains(permission.name);

  /// Whether the signed-in user sees the table [tableId], a group or a contract: every one but those unticked for them (redix-api #106 D1, D9).
  bool seesTable(String tableId) => !_unseenTables.contains(tableId);

  /// True while nothing is unticked for the signed-in user, so the VAT statement and the reconciliation, one document for everyone, are theirs (redix-api #106 R12); the
  /// periodic report asks no more than its permissions (findings row 498).
  bool get seesEveryTable => _unseenTables.isEmpty;

  /// True once the admin has let it in (BR-34).
  bool get isApproved => status == ProjectStatus.active || status == ProjectStatus.finished;

  /// True when the signed-in user may open it: it is a project their list holds, the admin let it in (BR-34), and they are not inactive in it
  /// (redix-api #126 D2).
  bool get mayOpen => !isNone && isApproved && !isInactive;

  /// True once the project is closed: the app offers no change on it (AC-04.1).
  bool get isFinished => status == ProjectStatus.finished;

  /// Whether the signed-in user may change what [permission] allows now: they hold it, and the project is not finished, which only reads (AC-04.1).
  bool mayChange(Permission permission) => !isFinished && may(permission);

  /// Why the signed-in user may not use what [permission] allows here, empty while they may: «يحتاج صلاحية «…»» (redix-api #208 R7).
  String lacking(Permission permission, WordGetters words) => may(permission) ? '' : permission.lackedIn(words);

  /// Why the signed-in user may not open a screen asking [needs], any one of them opening it, empty while they may or it asks none (redix-api #208 D15).
  String lackingAny(List<Permission> needs, WordGetters words) => needs.isEmpty || needs.any(may) ? '' : lacking(needs.first, words);

  /// Why the signed-in user may not change what [permission] allows now, empty while they may ([mayChange]): the project finished first, then the
  /// permission they lack (redix-api #208 R7).
  String refusal(Permission permission, WordGetters words) => isFinished ? words.projectsProjectFinished : lacking(permission, words);

  /// Why the signed-in user may not use what [permission] allows over the whole project, empty while they may: one document for everyone needs every
  /// table first (redix-api #106 R12), then [permission].
  String wholeLacking(Permission permission, WordGetters words) => seesEveryTable ? lacking(permission, words) : words.permissionsNeedsEveryTable;

  /// Why the signed-in user may not change what [permission] allows over the whole project now, empty while they may: every table first, then the
  /// project finished, then [permission] ([refusal]), as the web's `wholeRefusal` says it.
  String wholeRefusal(Permission permission, WordGetters words) => seesEveryTable ? refusal(permission, words) : words.permissionsNeedsEveryTable;

  /// Why the signed-in user may not use what [permission] allows on the table [tableId], empty while they may: the table hidden from them first, then
  /// [permission], as the web's `contractReportRefusal` says it (redix-api #208 R7, R13).
  String tableLacking(String tableId, Permission permission, WordGetters words) => seesTable(tableId) ? lacking(permission, words) : words.permissionsTableHidden;

  /// Whether the signed-in user may record an expense, revenue or the partners' equity here now, which opens Add entry (redix-api #208 D16, #226 D9).
  bool get mayEnterEntries => mayChange(Permission.recordEntries) || mayChange(Permission.recordRevenue) || mayChange(Permission.recordPartnersEquity);
}

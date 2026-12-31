// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../api/paged_list.dart';
import '../users/permission_request_status.dart';
import '../words/word_getters.g.dart';

/// A person's request to join a project they know only by its UUID (UC-075, redix-api #202 D4): waiting, or rejected and why. It names no project
/// before approval; approved, the project itself takes its place in their list (G5).
class JoinRequest {
  /// A request as the API sends it.
  JoinRequest.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      projectId = json['projectId'] as String,
      status = PermissionRequestStatus.values.byName(json['status'] as String),
      rejectionReason = json['rejectionReason'] as String;

  /// The request's id.
  final String id;

  /// The UUID they typed.
  final String projectId;

  /// Where it stands: waiting or rejected.
  final PermissionRequestStatus status;

  /// Why it was refused; empty while it waits.
  final String rejectionReason;

  /// True while it waits, so it is withdrawn rather than dismissed.
  bool get isWaiting => status == PermissionRequestStatus.waiting;
}

/// The signed-in person's requests to join projects, waiting or rejected, newest first (D4), read again after each renewal of the session, as the
/// projects are, so an approved one gives way to its project.
class JoinRequests extends PagedList<JoinRequest> {
  /// The requests of the person signed in through [session].
  JoinRequests(Session session) : super(session, '/join-requests/mine', 'joinProject', JoinRequest.fromJson, (request) => request.id) {
    readAgainOnRenewal();
  }

  /// Read only while the projects screen shows it, which reads it as it opens: the home a default project lands on never shows it, so a renewal there reads
  /// nothing for it (redix-api #232).
  @override
  bool get readsOnlyWhileShown => true;

  /// Asks to join the project whose UUID is [typed] (R1), replacing a request waiting there (R12). Returns an empty string once asked, otherwise the
  /// word key of the refusal, a UUID out of shape refused here first (R16).
  Future<String> ask(String typed) async => isProjectId(typed) ? await change('/join-requests', {'projectId': typed.trim()}) : WordKey.joinProjectInvalidProjectId;

  /// Withdraws [request] while it waits, or dismisses it once rejected (D4); answers as [ask] does.
  Future<String> remove(JoinRequest request) => deleteAt('/join-requests/${request.id}');
}

/// True when [typed] is a project's UUID as More info copies it, spaces around it aside (R16); the API checks it again.
bool isProjectId(String typed) => _projectId.hasMatch(typed.trim());

final _projectId = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

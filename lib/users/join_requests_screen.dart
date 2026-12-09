// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../format/date_format.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/reason_sheet.dart';
import '../ui/screen_title.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'join_request_screen.dart';
import 'joiners.dart';

/// «طلبات الانضمام» (UC-075, redix-api #202 D3), from the Project settings card, for whoever holds seeJoinRequests: each request waiting,
/// oldest first, who asks and when (R13); Approve opens the ticks to let them in with (D2), Reject asks why (D4).
class JoinRequestsScreen extends StatefulWidget {
  /// The requests waiting in [project], read and decided through [joiners].
  const JoinRequestsScreen({super.key, required this.project, required this.joiners});

  /// The screen's route.
  static const path = '/projects/:projectId/join-requests';

  /// The route of the join requests of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/join-requests';

  /// The row of the request [id]; its title names who asks, its subtitle how to reach them and when.
  static Key rowKey(String id) => Key('joinRequests.row.$id');

  /// The approve button of the request [id].
  static Key approveKey(String id) => Key('joinRequests.approve.$id');

  /// The reject button of the request [id].
  static Key rejectKey(String id) => Key('joinRequests.reject.$id');

  /// The project.
  final Project project;

  /// The requests, which decide them.
  final Joiners joiners;

  /// How to reach [joiner] and when they asked, a line each, on [project]'s clock (R13).
  static String askedBy(Joiner joiner, Project project) => [joiner.email, joiner.mobile, formatMoment(project.clockOf(joiner.askedAt))].where((line) => line.isNotEmpty).join('\n');

  /// Asks why [joiner] is refused and refuses them through [joiners], saying so once done (D4): the one Reject of the list and of the request's
  /// screen. Done once the sheet closes.
  static Future<void> reject(BuildContext context, Project project, Joiners joiners, Joiner joiner) {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return ReasonSheet.show(
      context,
      ReasonSheet(
        title: words.permissionRequestsRejectTitle.fill([joiner.displayName]),
        about: askedBy(joiner, project),
        reasonLabel: words.permissionRequestsRejectReason,
        sendLabel: words.permissionRequestsReject,
        onSend: (reason) async {
          final refusal = await joiners.reject(joiner, reason);
          if (refusal.isEmpty) {
            showMessage(messenger, words, 'joinRequest.rejected', values: [joiner.displayName]);
          }
          return refusal;
        },
      ),
    );
  }

  @override
  State<JoinRequestsScreen> createState() => _JoinRequestsScreenState();
}

class _JoinRequestsScreenState extends State<JoinRequestsScreen> {
  @override
  void initState() {
    super.initState();
    widget.joiners.loadOnOpen();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final project = widget.project;
    final approving = project.lacking(Permission.approveJoinRequests, words);
    final rejecting = project.lacking(Permission.rejectJoinRequests, words);
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.joinRequestsTitle, subject: project.name)),
      body: ApiListBody(
        list: widget.joiners,
        emptyText: words.joinRequestsEmpty,
        itemBuilder: (joiner) => ListTile(
          key: JoinRequestsScreen.rowKey(joiner.id),
          title: Text(joiner.displayName, key: JoinRequestsScreen.rowKey(joiner.id).title),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(JoinRequestsScreen.askedBy(joiner, project), key: JoinRequestsScreen.rowKey(joiner.id).subtitle),
              Wrap(
                spacing: 8,
                children: [
                  Tooltip(
                    message: approving,
                    child: TextButton(
                      key: JoinRequestsScreen.approveKey(joiner.id),
                      onPressed: approving.isEmpty ? () => context.push(JoinRequestScreen.pathOf(project.id, joiner.id), extra: project) : null,
                      child: Text(words.permissionRequestsApprove, key: JoinRequestsScreen.approveKey(joiner.id).label),
                    ),
                  ),
                  Tooltip(
                    message: rejecting,
                    child: TextButton(
                      key: JoinRequestsScreen.rejectKey(joiner.id),
                      onPressed: rejecting.isEmpty ? () => JoinRequestsScreen.reject(context, project, widget.joiners, joiner) : null,
                      child: Text(words.permissionRequestsReject, key: JoinRequestsScreen.rejectKey(joiner.id).label),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/act_once.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'join_requests.dart';
import '../projects/projects_screen.dart';

/// One of the person's requests to join a project, under the project list (UC-075, redix-api #202 D4): waiting, or rejected and why, over the UUID typed and no
/// project's name, with Withdraw or Dismiss.
class JoinRequestRow extends StatelessWidget {
  /// The row of [request], withdrawn or dismissed through [joins].
  const JoinRequestRow({super.key, required this.request, required this.joins});

  /// The request it shows.
  final JoinRequest request;

  /// The person's requests, which take it back.
  final JoinRequests joins;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final key = ProjectsScreen.joinRequestKey(request.id);
    final (stands, removeKey, removeWord) = request.isWaiting
        ? (words.projectsJoinWaiting, ProjectsScreen.withdrawKey(request.id), words.projectsJoinWithdraw)
        : (words.projectsJoinRejected.fill([request.rejectionReason]), ProjectsScreen.dismissKey(request.id), words.projectsJoinDismiss);
    return ListTile(
      key: key,
      title: Text(stands, key: key.title),
      subtitle: Text(request.projectId, key: key.subtitle, textDirection: TextDirection.ltr),
      trailing: ActOnce(
        builder: (once) => TextButton(key: removeKey, onPressed: once(() => showRefusalOf(context, joins.remove(request))), child: Text(removeWord, key: removeKey.label)),
      ),
    );
  }
}

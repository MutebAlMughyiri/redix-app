// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.


import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../approvals/approvals_screen.dart';
import '../home/home_screen.dart';
import '../projects/projects.dart';
import '../words/words.dart';
import 'entries_screen.dart';
import 'opened_entry.dart';
import '../ui/load_failure.dart';

/// Where a shared entry's link lands (redix-app #83): the one place that decides, from what the reader may do now, where the entry opens. Waiting, for whoever may decide it, in
/// Approvals on that entry alone (R7); otherwise on its sheet in القيود, saying where it stands (R8); not found when the reader's lists do not hold it (R9), and why with a way to try
/// again when they could not be read.
class EntryLinkScreen extends StatefulWidget {
  /// The landing of the entry [entryId] of the project [projectId], among [projects], the entry read alone through [openedOf].
  const EntryLinkScreen({super.key, required this.projectId, required this.entryId, required this.projects, required this.openedOf});

  /// The screen's route, the path a shared link names.
  static const path = '/projects/:projectId/entries/:entryId/open';

  /// The route of the entry [entryId] of the project [projectId].
  static String pathOf(String projectId, String entryId) => '/projects/$projectId/entries/$entryId/open';

  /// True when [location] is a shared entry's link, which sign-in opens once signed in (R8).
  static bool isLink(String location) => RegExp(r'^/projects/[^/]+/entries/[^/]+/open$').hasMatch(location);

  /// The line saying the entry cannot be found.
  static const notFoundKey = Key('entryLink.notFound');

  /// The spinner while the entry is looked for.
  static const loadingKey = Key('entryLink.loading');

  /// The project.
  final String projectId;

  /// The entry.
  final String entryId;

  /// The signed-in user's projects.
  final Projects projects;

  /// The entry a project's screen opens, read by its id alone, never with every entry of the project (redix-api findings row 401).
  final OpenedEntry Function(String projectId) openedOf;

  @override
  State<EntryLinkScreen> createState() => _EntryLinkScreenState();
}

class _EntryLinkScreenState extends State<EntryLinkScreen> {
  var _isNotFound = false;
  var _failure = '';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _land());
  }

  /// Reads the projects and the entry at once (redix-api #232): the entry of a project the person may not open is never shown, since the project is
  /// asked first below.
  Future<void> _land() async {
    final opened = widget.openedOf(widget.projectId);
    await Future.wait([widget.projects.load(), opened.open(widget.entryId)]);
    final project = widget.projects.byId(widget.projectId);
    if (!mounted) {
      return;
    }
    if (widget.projects.message.isNotEmpty) {
      setState(() => _failure = widget.projects.message);
      return;
    }
    if (project.isNone || opened.isNotFound) {
      setState(() => _isNotFound = true);
      return;
    }
    if (opened.message.isNotEmpty) {
      setState(() => _failure = opened.message);
      return;
    }
    final entry = opened.value;
    final router = GoRouter.of(context);
    final path = entry.isPending && project.may(Permission.seeApprovals) ? ApprovalsScreen.pathOfEntry(project.id, widget.entryId) : EntriesScreen.entryPathOf(project.id, entry);
    if (router.canPop()) {
      unawaited(router.pushReplacement(path, extra: project));
      return;
    }
    router.go(HomeScreen.pathOf(project.id));
    unawaited(router.push(path, extra: project));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: _failure.isNotEmpty
          ? LoadFailure(
              message: _failure,
              onRetry: () {
                setState(() => _failure = '');
                _land();
              },
            )
          : _isNotFound
          ? Padding(padding: const EdgeInsets.all(24), child: Text(Words.of(context).entriesNotFound, key: EntryLinkScreen.notFoundKey, textAlign: TextAlign.center))
          : const CircularProgressIndicator(key: EntryLinkScreen.loadingKey),
    ),
  );
}

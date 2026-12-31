// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../config/app_config.dart';
import '../projects/project.dart';
import '../ui/app_gap.dart';
import '../ui/bottom_button.dart';
import '../ui/form_error.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import '../users/holding_ticks.dart';
import 'join_requests_screen.dart';
import 'joiners.dart';
import '../users/table_ticks.dart';

/// A join request's approval (UC-075, redix-api #202 D2, G2), from «طلبات الانضمام»: who asks, then New user's role name and ticks, «يرى المشروع»
/// always and every table seen to start; Approve lets them in holding what is ticked, Reject asks why.
class JoinRequestScreen extends StatefulWidget {
  /// The request [requestId] waiting in [project], decided through [joiners], ticking which of its [tables] the person sees.
  const JoinRequestScreen({super.key, required this.project, required this.joiners, required this.requestId, required this.tables});

  /// The screen's route.
  static const path = '/projects/:projectId/join-requests/:requestId';

  /// The route of the request [requestId] of the project [projectId].
  static String pathOf(String projectId, String requestId) => '/projects/$projectId/join-requests/$requestId';

  /// Who asks: their name as its title, how to reach them and when as its subtitle.
  static const personKey = Key('joinRequest.person');

  /// What they are called in this project.
  static const roleNameKey = Key('joinRequest.roleName');

  /// The line that says why they could not be let in.
  static const messageKey = Key('joinRequest.message');

  /// The heading over the permissions.
  static const permissionsHeadingKey = Key('joinRequest.permissionsHeading');

  /// The tick of [permission]; See the project is always ticked.
  static Key permissionKey(Permission permission) => Key('joinRequest.${permission.name}');

  /// The button that lets them in.
  static const approveKey = Key('joinRequest.approve');

  /// The button that refuses them.
  static const rejectKey = Key('joinRequest.reject');

  /// The project.
  final Project project;

  /// The requests waiting, which decide this one.
  final Joiners joiners;

  /// The request's id.
  final String requestId;

  /// The project's tables, every one ticked until unticked.
  final ProjectTables tables;

  @override
  State<JoinRequestScreen> createState() => _JoinRequestScreenState();
}

class _JoinRequestScreenState extends State<JoinRequestScreen> {
  final _roleName = TextEditingController();
  final _ticked = {Permission.readProject, ...config.everyMember};
  final _unseen = <String>{};
  var _message = '';

  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
  }

  @override
  void dispose() {
    _roleName.dispose();
    super.dispose();
  }

  Joiner get _joiner => widget.joiners.byId(widget.requestId);

  Future<void> _approve() async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final joiner = _joiner;
    setState(() => _message = '');
    final refusal = await widget.joiners.approve(joiner, _roleName.text, _ticked, _unseen);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      showMessage(messenger, words, WordKey.joinRequestApproved, values: [joiner.displayName]);
      context.pop();
      return;
    }
    setState(() => _message = refusal);
  }

  /// Rejects the request as the list does, and goes back to the list once it no longer waits.
  Future<void> _reject() async {
    await JoinRequestsScreen.reject(context, widget.project, widget.joiners, _joiner);
    if (mounted && _joiner.isNone) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final joiner = _joiner;
    final naming = widget.project.lacking(Permission.nameRoles, words);
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.joinRequestTitle, subject: widget.project.name)),
      bottomNavigationBar: _decision(words),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: JoinRequestScreen.messageKey),
              ListTile(
                key: JoinRequestScreen.personKey,
                contentPadding: EdgeInsets.zero,
                title: Text(joiner.displayName, key: JoinRequestScreen.personKey.title),
                subtitle: Text(JoinRequestsScreen.askedBy(joiner, widget.project), key: JoinRequestScreen.personKey.subtitle),
              ),
              const SizedBox(height: AppGap.large),
              TextField(
                key: JoinRequestScreen.roleNameKey,
                controller: _roleName,
                enabled: naming.isEmpty,
                decoration: InputDecoration(labelText: words.usersRoleName, helperText: naming.isEmpty ? null : naming),
              ),
              const SizedBox(height: AppGap.large),
              HoldingTicks(
                project: widget.project,
                keyOf: JoinRequestScreen.permissionKey,
                headingKey: JoinRequestScreen.permissionsHeadingKey,
                ticked: _ticked,
                unseen: _unseen,
                tables: widget.tables,
                change: setState,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Approve and Reject, each gray without its own permission (redix-api #208 R7).
  Widget _decision(Words words) => BottomButton(
    buttonKey: JoinRequestScreen.approveKey,
    label: words.permissionRequestsApprove,
    onPressed: _approve,
    reason: widget.project.lacking(Permission.approveJoinRequests, words),
    second: BottomAction(
      key: JoinRequestScreen.rejectKey,
      label: words.permissionRequestsReject,
      onPressed: _reject,
      reason: widget.project.lacking(Permission.rejectJoinRequests, words),
    ),
  );
}

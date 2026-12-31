// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/act_once.dart';
import '../ui/app_gap.dart';
import '../ui/form_button_style.dart';
import '../ui/form_error.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'join_requests.dart';

/// «الوصول لمشروع قائم» (UC-075, redix-api #202 R1, R3), from the project list beside Register new project: the UUID of a project to type or paste,
/// where to find it, and why it could not be sent. Sent, the list shows the request waiting (D4).
class JoinProjectScreen extends StatefulWidget {
  /// The form, sending through [joins].
  const JoinProjectScreen({super.key, required this.joins});

  /// The person's join requests, which the one sent joins.
  final JoinRequests joins;

  /// The screen's route.
  static const path = '/projects/join';

  /// The project's UUID.
  static const projectIdKey = Key('joinProject.projectId');

  /// Where to find it.
  static const hintKey = Key('joinProject.hint');

  /// The button that sends the request.
  static const sendKey = Key('joinProject.send');

  /// The line that says why it could not be sent.
  static const messageKey = Key('joinProject.error');

  @override
  State<JoinProjectScreen> createState() => _JoinProjectScreenState();
}

class _JoinProjectScreenState extends State<JoinProjectScreen> {
  final _projectId = TextEditingController();
  var _message = '';

  @override
  void dispose() {
    _projectId.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _message = '');
    final refusal = await widget.joins.ask(_projectId.text);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      showMessage(messenger, words, WordKey.joinProjectSent);
      context.pop();
      return;
    }
    setState(() => _message = refusal);
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(words.projectsJoin, key: ScreenTitle.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: JoinProjectScreen.messageKey),
              TextField(
                key: JoinProjectScreen.projectIdKey,
                controller: _projectId,
                autofocus: true,
                autocorrect: false,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: words.joinProjectProjectId),
              ),
              const SizedBox(height: AppGap.small),
              Text(words.joinProjectHint, key: JoinProjectScreen.hintKey, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: AppGap.larger),
              ActOnce(
                builder: (once) => FilledButton(
                  key: JoinProjectScreen.sendKey,
                  onPressed: once(_send),
                  style: formButtonStyle,
                  child: Text(words.joinProjectSend, key: JoinProjectScreen.sendKey.label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

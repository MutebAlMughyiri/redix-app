// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../ui/messages.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'project.dart';

/// Makes [project] the default project of [session], or clears it when it already is, the one way the star and Settings both change it. Once a project becomes the
/// default, a message says so (the owner, 8 Nov 2026); a refusal says why.
Future<void> toggleDefaultProject(BuildContext context, Session session, Project project) async {
  final words = Words.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final isDefault = session.mine.defaultProjectId == project.id;
  final refusal = await showRefusalOf(context, isDefault ? session.mine.removeDefaultProject() : session.mine.setDefaultProject(project.id));
  if (refusal.isEmpty && !isDefault) {
    showMessage(messenger, words, WordKey.projectsDefaultSet, values: [project.name]);
  }
}

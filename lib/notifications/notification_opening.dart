// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:go_router/go_router.dart';

import '../projects/projects.dart';
import 'notification_row.dart';
import 'notifications.dart';

/// What a tap on a notification does, the same on its row in the bell and on its push (UC-036, redix-app #52 R3).
extension NotificationOpening on NotificationRow {
  /// Marks it seen among [notifications], and opens through [router] what it is about among [projects].
  void open(GoRouter router, Notifications notifications, Projects projects) {
    unawaited(notifications.markRead(this));
    final project = projects.byId(projectId);
    if (kind.isAboutProject || project.isNone) {
      router.go(kind.outside);
      return;
    }
    unawaited(router.push(kind.opens(this), extra: project));
  }
}

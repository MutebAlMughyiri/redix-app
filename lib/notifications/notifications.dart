// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import 'notification_row.dart';

/// What the signed-in person was told (UC-036), read again after each renewal of the session, as the projects are, so the bell counts what came
/// while the app was behind another once it returns to the screen (the owner, 28 Dec 2026).
class Notifications extends ApiList<NotificationRow> {
  /// What the person signed in through [session] was told.
  Notifications(Session session) : super(session, '/notifications', 'notifications', NotificationRow.fromJson) {
    readAgainOnRenewal();
  }

  /// How many were not seen yet.
  int get unread => all.where((row) => !row.isRead).length;

  /// Marks [row] as seen.
  Future<String> markRead(NotificationRow row) => change('/notifications/${row.id}/read', {});
}

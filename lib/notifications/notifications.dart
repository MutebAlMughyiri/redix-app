// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../api/counts.dart';
import '../api/paged_list.dart';
import 'notification_row.dart';

/// What the signed-in person was told (UC-036), read again after each renewal of the session, as the projects are, so the bell counts what came
/// while the app was behind another once it returns to the screen (the owner, 28 Dec 2026).
class Notifications extends PagedList<NotificationRow> {
  /// What the person signed in through [session] was told.
  Notifications(Session session)
    : unread = Counts(session, '/notifications/unread', 'notifications'),
      super(session, '/notifications', 'notifications', NotificationRow.fromJson, (row) => row.id) {
    readAgainOnRenewal();
  }

  /// How many were not seen yet, under the name `unread`: what the bell counts, read on its own, since the phone holds only the pages it read (redix-api #235 D7).
  final Counts unread;

  /// Read only while the Notifications screen shows it: the bell reads its count alone.
  @override
  bool get readsOnlyWhileShown => true;

  /// Reads the first page, while it shows, and the count not seen beside it, so marking one seen counts again.
  @override
  Future<void> load() async {
    await Future.wait([super.load(), unread.load()]);
  }

  /// Marks [row] as seen.
  Future<String> markRead(NotificationRow row) => change('/notifications/${row.id}/read', {});
}

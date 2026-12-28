// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../format/date_format.dart';
import '../projects/projects.dart';
import '../ui/api_list_body.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'notification_opening.dart';
import 'notification_row.dart';
import 'notifications.dart';
import '../ui/list_search.dart';
import '../ui/search_scope.dart';
import '../ui/search_icons.dart';
import '../words/word_fill.dart';
import '../format/parts_line.dart';

/// What the person was told (UC-036), newest first. Tapping one opens what it is about.
class NotificationsScreen extends StatefulWidget {
  /// The list of [notifications], whose [projects] it opens.
  const NotificationsScreen({super.key, required this.notifications, required this.projects});

  /// The address of the screen.
  static const path = '/notifications';

  /// The row of the notification [id].
  static Key rowKey(String id) => Key('notifications.row.$id');

  /// What the person was told.
  final Notifications notifications;

  /// The projects they are about.
  final Projects projects;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    widget.notifications.loadOnOpen();
    widget.projects.loadOnOpenOnce();
  }

  /// What [row] says in [words]: one about an entry names the entry by its number, never its amount, which a lock screen would show, as the
  /// API's Kind.TextIn says it on the phone and in the email (the owner, 28 Dec 2026).
  String _textOf(Words words, NotificationRow row) =>
      row.entryNumber == 0 ? words.text('notifications.${row.kind}') : words.text('notifications.${row.kind}Numbered').fill(['${row.entryNumber}']);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return SearchScope(
      child: Scaffold(
        appBar: AppBar(title: Text(words.notificationsTitle, key: ScreenTitle.titleKey), actions: const [SearchIcons()]),
        body: ApiListBody<NotificationRow>(
          list: widget.notifications,
          emptyText: words.notificationsEmpty,
          search: ListSearch(hint: words.commonSearchIn.fill([words.notificationsTitle]), textOf: (row) => partsLine([_textOf(words, row), row.projectName])),
          itemBuilder: (row) => ListTile(
            key: NotificationsScreen.rowKey(row.id),
            leading: Icon(row.isRead ? Icons.notifications_none : Icons.notifications_active, key: NotificationsScreen.rowKey(row.id).icon),
            title: Text(_textOf(words, row), key: NotificationsScreen.rowKey(row.id).title, style: row.isRead ? null : const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(partsLine([row.projectName, formatDate(widget.projects.byId(row.projectId).clockOf(row.at))]), key: NotificationsScreen.rowKey(row.id).subtitle),
            onTap: () => row.open(GoRouter.of(context), widget.notifications, widget.projects),
          ),
        ),
      ),
    );
  }
}

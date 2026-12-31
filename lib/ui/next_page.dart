// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_list.dart';
import 'load_failure.dart';

/// Reads the next page of [list] as the person scrolls its screen toward the end, within half a screen of it (redix-api #235 R5): no Show more button (the owner, 30 Dec
/// 2026). The lists scroll always (`ApiListBody.physics`), so a drag past the end of a page too short to scroll is a scroll too, and scrolling back up reads nothing. [ApiList.more] reads once however often it is
/// asked, and nothing once no page follows; after a page that could not be read, only Retry asks again, so scrolling does not ask the API at every move.
class NextPageOnScroll extends StatelessWidget {
  /// Reads the next page of [list] as [child], the screen that scrolls it, scrolls near its end.
  const NextPageOnScroll({super.key, required this.list, required this.child});

  /// The list read a page at a time.
  final ApiList<Object?> list;

  /// The screen that scrolls the list.
  final Widget child;

  /// Asks for the next page when [scroll], of [child] itself rather than a list inside it, moved toward the end and is within half a screen of it.
  bool _askNearEnd(ScrollNotification scroll) {
    if (scroll.depth == 0 && _towardEnd(scroll) && list.moreMessage.isEmpty && scroll.metrics.extentAfter < scroll.metrics.viewportDimension / 2) {
      unawaited(list.more());
    }
    return false;
  }

  /// True when [scroll] moved its list toward the end, or pulled it past the end.
  static bool _towardEnd(ScrollNotification scroll) => switch (scroll) {
    ScrollUpdateNotification(:final scrollDelta?) => scrollDelta > 0,
    OverscrollNotification(:final overscroll) => overscroll > 0,
    _ => false,
  };

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(onNotification: _askNearEnd, child: child);
}

/// The row under a list read a page at a time: a spinner while its next page is read, why it could not be with Retry, and nothing otherwise (redix-api #235 R5).
class NextPageRow extends StatelessWidget {
  /// The row under [list].
  const NextPageRow({super.key, required this.list});

  /// The list read a page at a time.
  final ApiList<Object?> list;

  /// The spinner shown while the next page is read.
  static const loadingKey = Key('apiList.nextLoading');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: list,
    builder: (context, _) => list.moreMessage.isNotEmpty
        ? LoadFailure(message: list.moreMessage, onRetry: () => unawaited(list.more()))
        : list.isReadingMore
        ? const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(key: loadingKey)),
          )
        : const SizedBox.shrink(),
  );
}

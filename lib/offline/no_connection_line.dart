// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/date_format.dart';
import '../ui/app_color.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'connection.dart';

/// One line over every screen while the API cannot be reached, «بدون شبكة — آخر تحديث: …» with the time of the oldest copy shown since, «بدون شبكة» alone while none was:
/// the app's frame draws it, so no screen places it (redix-app #93 R5, R7, D1). It takes the status bar's space, and the screen under it starts below it (R12). The
/// frame keeps one shape with or without it, so no screen under it is built again when the network comes and goes.
class NoConnectionLine extends StatelessWidget {
  /// The line over [child] while [connection] is cut.
  const NoConnectionLine({super.key, required this.connection, required this.child});

  /// Whether the API answers.
  final Connection connection;

  /// The screen under the line.
  final Widget child;

  /// The line's words.
  static const lineKey = Key('offline.noConnectionLine');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: connection,
    builder: (context, _) => Column(
      children: [
        connection.isCut ? _line(context) : const SizedBox.shrink(),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: connection.isCut, child: child)),
      ],
    ),
  );

  /// The line, in the status bar's space: the time of the oldest copy shown since the API stopped answering, when one was.
  Widget _line(BuildContext context) {
    final words = Words.of(context);
    final text = connection.hasShownACopy ? words.offlineLastUpdated.fill([formatMoment(connection.oldestCopy.toLocal())]) : words.offlineNoConnection;
    return Material(
      color: AppColor.noticeSurface.of(context),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          width: double.infinity,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text(text, key: lineKey)),
        ),
      ),
    );
  }
}

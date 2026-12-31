// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../format/parts_line.dart';
import '../home/home_screen.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'outbox.dart';
import 'waiting_screen.dart';

/// What waits on this phone for the network in a project, on its home (UC-029): how many entries, on a card that opens them, and nothing while none waits.
class OutboxCard extends StatelessWidget {
  /// The card of the entries of the project [projectId] waiting in [outbox].
  const OutboxCard({super.key, required this.outbox, required this.projectId});

  /// The entries waiting on this phone for the network.
  final Outbox outbox;

  /// The project whose entries it counts.
  final String projectId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: outbox,
    builder: (context, _) {
      final waiting = outbox.of(projectId).length;
      return waiting == 0
          ? const SizedBox.shrink()
          : Card.filled(
              key: HomeScreen.waitingKey(projectId).card,
              child: ListTile(
                key: HomeScreen.waitingKey(projectId),
                title: Text(partsLine([Words.of(context).offlineTitle, '$waiting']), key: HomeScreen.waitingKey(projectId).title),
                onTap: () => context.push(WaitingScreen.pathOf(projectId)),
              ),
            );
    },
  );
}

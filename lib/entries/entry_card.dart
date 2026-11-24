// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'entries_screen.dart';
import 'entry_row.dart';

/// An entry on a list: what it was for, how much, and who entered it when someone else did, its details line led by its «رقم القيد» (redix-api #128, D5). Where it stands is its
/// frame's color alone; its page says the rest, a rejection's reason included (the owner, 9 Nov 2026).
class EntryCard extends StatelessWidget {
  /// The tile of [entry], calling [onTap], marked as the one chosen when [isChosen], as the share screen marks where a file goes (redix-app #115).
  const EntryCard({super.key, required this.entry, required this.onTap, this.isChosen = false});

  /// The entry.
  final EntryRow entry;

  /// Called when it is tapped.
  final VoidCallback onTap;

  /// True for the entry chosen, which the tile shows selected.
  final bool isChosen;

  /// The card's line under [entry]'s title, in [words]: its number, what it is unless an expense, its supplier, its date, and who entered it when someone else did. The
  /// home-screen widget's rows read it too, so a row says what the card says (redix-app #86 D9).
  static String detailsOf(EntryRow entry, Words words) =>
      partsLine([entry.numberIn(words), if (!entry.isExpense) words.text(entry.kind.wordKey), entry.supplierName, formatDate(entry.date), if (!entry.isMine) words.entriesEnteredBy.fill([entry.authorName])]);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      key: EntriesScreen.rowKey(entry.id),
      onTap: onTap,
      selected: isChosen,
      title: Text(entry.title, key: EntriesScreen.rowKey(entry.id).title),
      subtitle: Text(detailsOf(entry, Words.of(context)), key: EntriesScreen.detailsKey(entry.id)),
      trailing: Text(formatMoney(entry.amount), key: EntriesScreen.rowKey(entry.id).trailing, style: theme.textTheme.titleSmall),
    );
  }
}

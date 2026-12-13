// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import '../format/date_format.dart';
import '../ui/arabic_spelling.dart';
import 'entries_count.dart';
import 'entry_filter.dart';
import 'newest_entries.dart';

/// A project's entries as the Entries screen searches them, on the API, a page at a time (redix-app #104): what was typed, whose, which kinds, where they stand, when and
/// which «رقم القيد» (redix-api #128), as many at a time as this phone shows, Show more reading as many again. No screen reads every entry for it.
class SearchedEntries extends NewestEntries {
  /// The entries of the project [projectId], seen through [session], searched as many at a time as [localConfig] keeps; only those a shared file can go on, for the share
  /// screen, when [attachable] (redix-app #115 D3, D6).
  SearchedEntries(super.session, super.projectId, super.localConfig, {this.attachable = false}) : count = EntriesCount(session, projectId);

  /// True to keep only the entries the signed-in user may put a shared file on, as the API decides (redix-app #115 D6), whatever the search.
  final bool attachable;

  /// What narrows the entries; [search] reads them again once it changes.
  var filter = EntryFilter();

  /// How many entries [filter] keeps of those the user sees, read beside each search the Entries screen makes, never the share screen's (redix-api findings row 337).
  final EntriesCount count;

  /// Read only while its screen shows it, so an Undo on Home never reads the Entries screen's list before it was opened (redix-app #122 R7).
  @override
  bool get readsOnlyWhileShown => true;

  @override
  Map<String, Object> get query => {
    if (filter.text.trim().isNotEmpty) 'text': typedForApi(filter.text),
    if (filter.onlyMine) 'mine': 'true',
    if (filter.chosenKinds.isNotEmpty) 'kinds': [for (final kind in filter.chosenKinds) kind.name],
    if (filter.chosenStatuses.isNotEmpty) 'statuses': [for (final status in filter.chosenStatuses) status.name],
    if (filter.hasPeriod) 'from': apiDate(filter.period.start),
    if (filter.hasPeriod) 'to': apiDate(filter.period.end),
    if (filter.hasEnteredOn) 'enteredFrom': apiDate(filter.enteredOn.start),
    if (filter.hasEnteredOn) 'enteredTo': apiDate(filter.enteredOn.end),
    if (filter.hasNumber) 'number': '${filter.number}',
    if (attachable) 'attachable': 'true',
  };

  /// Shows the first page with nothing typed or chosen, as the Entries screen and the share screen open: a search does not outlive its screen (redix-app #104, D4); given
  /// [enteredOn], a day yyyy-MM-dd, the entries a day's notice opens (redix-api #121 R2).
  void open({String enteredOn = ''}) {
    filter = EntryFilter(enteredOn: enteredOn);
    openFirstPage();
    _count();
  }

  /// Reads the first page again with [filter] as it now stands, and its count beside it.
  Future<void> search() {
    _count();
    return readFirstPage();
  }

  void _count() {
    if (!attachable) {
      unawaited(count.countFor(query));
    }
  }
}

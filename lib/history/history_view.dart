// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/api_list_body.dart';
import '../ui/filter_line.dart';
import '../ui/list_search.dart';
import '../ui/screen_title.dart';
import '../ui/search_scope.dart';
import '../ui/search_icons.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'history_list.dart';
import '../ui/show_more.dart';
import '../projects/project.dart';
import '../format/date_format.dart';
import '../format/parts_line.dart';

/// The one history screen (redix-app #101, #104, redix-api #86): its title over the subject it is of, the search icon with the filters', the shared search line, which
/// the API searches, with its filters folded under the arrow, a chip choosing every thing it covers or one and a chip choosing everyone, «أنا» or one person; the lines
/// newest first, and المزيد while more may follow. Every history screen gives it its list, its things, its people, what they are read from and its keys, and draws
/// nothing of its own (redix-api findings row 405).
class HistoryView extends StatelessWidget {
  /// The screen of [history], called [title], of [subject], whose things are [choices] (id and name), each called a [choiceLabel], filtered by [people] (id and name),
  /// both read from [sources] beside the history, each part keyed by its screen.
  const HistoryView({
    super.key,
    required this.history,
    required this.project,
    required this.title,
    required this.subject,
    this.sources = const [],
    required this.choiceLabel,
    required this.choices,
    required this.people,
    required this.choiceChipKey,
    required this.allKey,
    required this.choiceKey,
    required this.personChipKey,
    required this.personKey,
    required this.lineKey,
    required this.moreKey,
  });

  /// The history shown.
  final HistoryList history;

  /// The project whose clock its times are shown on: the one it is the history of, or the one the person works in (findings row 418).
  final Project project;

  /// What the history is called, the title bar's and the empty search line's.
  final String title;

  /// What it is the history of: the project, or the person whose own it is.
  final String subject;

  /// What [choices] and [people] are read from besides the history, which draw it again once they change.
  final List<Listenable> sources;

  /// What one of its things is called, which the chip choosing them says before the one chosen.
  final String choiceLabel;

  /// The things to filter by, each its id and its name, as [sources] hold them now.
  final List<(String, String)> Function() choices;

  /// The people to filter by, each their id and their name, as [sources] hold them now; the signed-in user among them shows as «أنا».
  final List<(String, String)> Function() people;

  /// The chip opening the list of things.
  final Key choiceChipKey;

  /// Every thing, in that list.
  final Key allKey;

  /// The thing [id], in that list.
  final Key Function(String id) choiceKey;

  /// The chip opening the list of people.
  final Key personChipKey;

  /// The person [id] in that list; empty for everyone.
  final Key Function(String id) personKey;

  /// The line [id].
  final Key Function(int id) lineKey;

  /// The button reading the next page.
  final Key moreKey;

  List<Widget> _filters(Words words) {
    final values = [('', words.historyAll), ...choices()];
    final everyone = [('', words.historyAll), if (history.myId.isNotEmpty) (history.myId, words.historyMe), ...people().where((person) => person.$1 != history.myId)];
    return [
      FilterLine.choice<(String, String)>(
        key: choiceChipKey,
        label: choiceLabel,
        values: values,
        chosen: values.firstWhere((value) => value.$1 == history.chosenId, orElse: () => values.first),
        labelOf: (value) => value.$2,
        keyOf: (value) => value.$1.isEmpty ? allKey : choiceKey(value.$1),
        onChanged: (value) => history.filter(value.$1, history.by),
      ),
      FilterLine.choice<(String, String)>(
        key: personChipKey,
        label: words.historyPerson,
        values: everyone,
        chosen: everyone.firstWhere((person) => person.$1 == history.by, orElse: () => everyone.first),
        labelOf: (person) => person.$2,
        keyOf: (person) => personKey(person.$1),
        onChanged: (person) => history.filter(history.chosenId, person.$1),
      ),
    ];
  }

  Widget _line(HistoryLine line, Words words) => Card.outlined(
    key: lineKey(line.id),
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(line.icon, key: lineKey(line.id).icon),
      title: Text(line.textIn(words, project), key: lineKey(line.id).title),
      subtitle: Text(partsLine([line.whoIn(words), formatMoment(project.clockOf(line.at))]), key: lineKey(line.id).subtitle),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return SearchScope(
      onTyped: history.search,
      child: Scaffold(
        appBar: AppBar(
          title: ScreenTitle(title, subject: subject),
          actions: [ListenableBuilder(listenable: history, builder: (context, _) => SearchIcons.andFilters(filtersInUse: history.isFiltered))],
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([history, ...sources]),
          builder: (context, _) => ApiListBody<HistoryLine>(
            list: history,
            emptyText: words.historyEmpty,
            search: ListSearch.onApi(hint: words.commonSearchIn.fill([title]), filters: _filters(words)),
            itemBuilder: (line) => _line(line, words),
            listOf: (items) => ListView(
              padding: ApiListBody.padding,
              physics: ApiListBody.physics,
              children: [
                ...items,
                if (history.mayHaveMore) ShowMore(buttonKey: moreKey, label: words.historyMore, more: history.more),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

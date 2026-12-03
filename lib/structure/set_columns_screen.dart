// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/bottom_button.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'add_column_dialog.dart';
import 'column_row.dart';
import 'column_sets.dart';
import 'columns.dart';
import 'edit_column_dialog.dart';
import 'project_lists.dart';
import 'set_column.dart';

/// The columns of one of a project's column sets (UC-013, redix-api #193): each what an entry of every table using the set is asked, added, renamed, dragged and removed, but for
/// the date and the amount, which every set has (R7).
class SetColumnsScreen extends StatefulWidget {
  /// The screen of the set [setId] of [project], one of its [sets], showing its [columns], which may offer one of the project's [lists].
  const SetColumnsScreen({super.key, required this.project, required this.setId, required this.sets, required this.columns, required this.lists});

  /// The project the set belongs to.
  final Project project;

  /// The set.
  final String setId;

  /// The project's sets, for its name.
  final ColumnSets sets;

  /// Its columns.
  final Columns columns;

  /// The project's lists, which a column may offer.
  final ProjectLists lists;

  /// The screen's route.
  static const path = '/projects/:projectId/column-sets/:setId';

  /// The route of the columns of the set [setId] of the project [projectId].
  static String pathOf(String projectId, String setId) => '/projects/$projectId/column-sets/$setId';

  /// The line that says a column is dragged into order.
  static const hintKey = Key('columns.hint');

  /// The button that adds a column.
  static const addKey = Key('columns.add');

  /// The name, in the dialogs that add and change.
  static const columnNameKey = Key('columns.columnName');

  /// What the column holds, in the Add column dialog.
  static const holdsKey = Key('columns.holds');

  /// The line that says what is gray is held by a column of the set already.
  static const holdsTakenKey = Key('columns.holdsTaken');

  /// The heading of the group named by the word [wordKey], in that choice.
  static Key holdsGroupKey(String wordKey) => Key('columns.holdsGroup.$wordKey');

  /// The choice [value] of what a column holds: what it holds by its name, or a list by its id.
  static Key holdsOptionKey(String value) => Key('columns.holdsOption.$value');

  /// The choices of the column's list, in the Edit column dialog.
  static const choicesKey = Key('columns.choices');

  /// The line that says the date and the amount are not removed, in the Edit column dialog.
  static const fixedColumnKey = Key('columns.fixedColumn');

  /// Whether entry requires it, in the dialogs that add and change.
  static const requiredKey = Key('columns.required');

  /// Whether it prints, in the dialogs that add and change.
  static const showInReportsKey = Key('columns.showInReports');

  /// The row of the column [id].
  static Key rowKey(String id) => Key('columns.row.$id');

  /// The handle that drags the column [id].
  static Key handleKey(String id) => Key('columns.handle.$id');

  /// The name of the column [id].
  static Key nameKey(String id) => Key('columns.name.$id');

  /// What the column [id] is.
  static Key detailsKey(String id) => Key('columns.details.$id');

  /// The ⋮ of the column [id] (redix-app #102: no pencil button).
  static Key menuKey(String id) => Key('columns.menu.$id');

  /// Edit, in a column's ⋮.
  static const editKey = Key('columns.edit');

  /// The mark saying the column [id] is fixed.
  static Key chipKey(String id) => Key('columns.chip.$id');

  @override
  State<SetColumnsScreen> createState() => _SetColumnsScreenState();
}

class _SetColumnsScreenState extends State<SetColumnsScreen> {
  @override
  void initState() {
    super.initState();
    widget.sets.loadOnOpen();
    widget.lists.loadOnOpen();
    widget.columns.loadOnOpen();
  }

  /// What removing [column] asks (redix-api #193, R7, G1): values it keeps go, from so many tables and entries; what an entry keeps in its own place stays; and an account's says
  /// that new entries will move none. One the API could not count is asked plainly.
  Future<String> _removeQuestion(SetColumn column, Words words) async {
    final use = await widget.columns.useOf(column);
    if (use.entries == Columns.uncounted) {
      return words.swipeQuestion;
    }
    if (column.holds.isValue) {
      return words.columnsRemoveValues.fill([column.name, '${use.tables}', '${use.entries}']);
    }
    return [words.columnsRemoveFact.fill([column.name, '${use.entries}']), if (column.holds == ColumnHolds.account) words.columnsRemoveAccount].join('\n');
  }

  Widget _row(SetColumn column) => SwipeToRemove(
    key: SetColumnsScreen.rowKey(column.id),
    rowKey: SetColumnsScreen.rowKey(column.id),
    mayRemove: widget.project.mayChangeStructure && !column.holds.isFixed,
    onRemove: () => widget.columns.delete(column),
    question: (words) => _removeQuestion(column, words),
    child: ColumnRow(
      column: column,
      listName: widget.lists.byId(column.listId).name,
      index: widget.columns.all.indexOf(column),
      mayChange: widget.project.mayChangeStructure,
      onEdit: () => showDialog<void>(
        context: context,
        builder: (_) => EditColumnDialog(column: column, columns: widget.columns),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.sets, widget.lists]),
    builder: (context, _) {
      final words = Words.of(context);
      final mayChange = widget.project.mayChangeStructure;
      return Scaffold(
        appBar: AppBar(title: ScreenTitle(words.columnsTitle, subject: widget.sets.nameOf(widget.setId))),
        bottomNavigationBar: BottomButton.add(
          buttonKey: SetColumnsScreen.addKey,
          label: words.columnsNew,
          onPressed: mayChange ? () => showDialog<void>(context: context, builder: (_) => AddColumnDialog(columns: widget.columns, lists: widget.lists)) : null,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mayChange)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(words.columnsHint, key: SetColumnsScreen.hintKey, style: Theme.of(context).textTheme.bodySmall),
              ),
            Expanded(
              child: ApiListBody(
                list: widget.columns,
                emptyText: words.columnsEmpty,
                itemBuilder: _row,
                listOf: (rows) => ReorderableListView(
                  padding: ApiListBody.padding,
                  physics: ApiListBody.physics,
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) => showRefusalOf(context, widget.columns.move(from, to)),
                  children: rows,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

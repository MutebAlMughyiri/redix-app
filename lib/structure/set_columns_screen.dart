// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../entries/movement_type.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'column_adders.dart';
import 'column_row.dart';
import 'column_sets.dart';
import 'columns.dart';
import 'printed_columns.dart';
import 'project_lists.dart';
import 'set_column.dart';

/// The columns of one of a project's column sets (UC-013, redix-api #193, R45): each what an entry of every table using the set is asked, renamed, switched, dragged and removed in
/// its row, but for the fixed ones (R7, R47, R60); what a tap adds under them; and the table as a report prints it. Each tap is saved at once.
class SetColumnsScreen extends StatefulWidget {
  /// The screen of the set [setId] of [project], one of its [sets], showing its [columns], which may offer one of the project's [lists].
  const SetColumnsScreen({super.key, required this.project, required this.setId, required this.sets, required this.columns, required this.lists});

  /// The project the set belongs to.
  final Project project;

  /// The set.
  final String setId;

  /// The project's sets, for its name and how many tables use it.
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

  /// The line that says how many tables use the set (R59).
  static const usedByKey = Key('columns.usedBy');

  /// The heading over what a tap adds.
  static const addersTitleKey = Key('columns.addersTitle');

  /// The heading of the parts of the entry, among what a tap adds.
  static const partsKey = Key('columns.ofEntry');

  /// The heading of the values, among what a tap adds.
  static const valuesKey = Key('columns.values');

  /// The heading of the lists, among what a tap adds.
  static const listsKey = Key('columns.lists');

  /// What adds a column of [value]: what it holds by its name, or a list by its id; `list` adds a new list.
  static Key addKey(String value) => Key('columns.add.$value');

  /// The heading over the table as a report prints it.
  static const printedTitleKey = Key('columns.printedTitle');

  /// The table as a report prints it.
  static const printedKey = Key('columns.printed');

  /// The heading of the column [id] in it.
  static Key printedHeadKey(String id) => Key('columns.printedHead.$id');

  /// The cell of the column [id] in its entry of [movement].
  static Key printedCellKey(MovementType movement, String id) => Key('columns.printedCell.${movement.name}.$id');

  /// Whether entry requires the column [id].
  static Key requiredKey(String id) => Key('columns.required.$id');

  /// Whether the column [id] prints.
  static Key reportsKey(String id) => Key('columns.reports.$id');

  /// The row of the column [id].
  static Key rowKey(String id) => Key('columns.row.$id');

  /// The handle that drags the column [id].
  static Key handleKey(String id) => Key('columns.handle.$id');

  /// The name of the column [id].
  static Key nameKey(String id) => Key('columns.name.$id');

  /// What the column [id] is.
  static Key detailsKey(String id) => Key('columns.details.$id');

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

  /// What removing [column] asks (redix-api #193, R7, G1): values it keeps go, from so many tables and entries; what an entry keeps in its own place stays. One the API could not
  /// count is asked plainly.
  Future<String> _removeQuestion(SetColumn column, Words words) async {
    final use = await widget.columns.useOf(column);
    if (use.entries == Columns.uncounted) {
      return words.swipeQuestion;
    }
    return column.holds.isValue
        ? words.columnsRemoveValues.fill([column.name, '${use.tables}', '${use.entries}'])
        : words.columnsRemoveFact.fill([column.name, '${use.entries}']);
  }

  void _rename(SetColumn column) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.categoriesRename,
        label: words.columnsName,
        saveLabel: words.columnsSave,
        name: column.name,
        onSave: (name) => widget.columns.edit(column, name, isRequired: column.isRequired, showInReports: column.showInReports),
      ),
    );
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
      onRename: () => _rename(column),
      onSwitch: ({required isRequired, required showInReports}) =>
          showRefusalOf(context, widget.columns.edit(column, column.name, isRequired: isRequired, showInReports: showInReports)),
    ),
  );

  /// What stands over the rows: that they are dragged, and how many tables use the set.
  Widget _head(Words words) {
    final tables = widget.sets.tablesOf(widget.setId);
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.project.mayChangeStructure) Text(words.columnsHint, key: SetColumnsScreen.hintKey, style: small),
          if (tables > 0) Text(words.columnsUsedBy.fill(['$tables']), key: SetColumnsScreen.usedByKey, style: small),
        ],
      ),
    );
  }

  /// What stands under the rows: what a tap adds, and the table as a report prints it.
  Widget _foot() => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        ColumnAdders(columns: widget.columns, lists: widget.lists, mayChange: widget.project.mayChangeStructure),
        PrintedColumns(columns: widget.columns.all, today: widget.project.todayBy(widget.columns.clock)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.sets, widget.lists]),
    builder: (context, _) {
      final words = Words.of(context);
      return Scaffold(
        appBar: AppBar(title: ScreenTitle(words.columnsTitle, subject: widget.sets.nameOf(widget.setId))),
        body: ApiListBody(
          list: widget.columns,
          emptyText: words.columnsEmpty,
          itemBuilder: _row,
          listOf: (rows) => ReorderableListView(
            padding: ApiListBody.padding,
            physics: ApiListBody.physics,
            buildDefaultDragHandles: false,
            header: _head(words),
            footer: _foot(),
            onReorderItem: (from, to) => showRefusalOf(context, widget.columns.move(from, to)),
            children: rows,
          ),
        ),
      );
    },
  );
}

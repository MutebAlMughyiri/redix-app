// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/app_color.dart';
import '../ui/bottom_button.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'column_dialog.dart';
import 'project_column.dart';
import 'project_columns.dart';

/// Columns, as the web's page shows them (UC-013, redix-api #196 R2, D3): the project's columns in the one order of every table and of Add entry, dragged into it;
/// each with «ثابت» on the five every table ticks, what it holds - a list with its choices -, whether reports print it and how many tables tick it. A tap opens its
/// dialog; a swipe removes one but a fixed one, from every table, after saying what it takes (G3); New column adds one, gray for whoever may not shape the structure.
class ColumnsScreen extends StatefulWidget {
  /// The screen of the [columns] of [project], counting the tables of [categories] ticking each.
  const ColumnsScreen({super.key, required this.project, required this.columns, required this.categories});

  /// The project.
  final Project project;

  /// Its columns.
  final ProjectColumns columns;

  /// Its structure, whose tables tick the columns.
  final Categories categories;

  /// The screen's route.
  static const path = '/projects/:projectId/columns';

  /// The route of the columns of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/columns';

  /// The line that says the order is every table's.
  static const hintKey = Key('columns.hint');

  /// New column.
  static const addKey = Key('columns.add');

  /// The row of the column [id].
  static Key rowKey(String id) => Key('columns.row.$id');

  /// The handle that drags the column [id].
  static Key handleKey(String id) => Key('columns.handle.$id');

  /// The name of the column [id].
  static Key nameKey(String id) => Key('columns.name.$id');

  /// What the column [id] holds, whether reports print it and how many tables tick it.
  static Key detailsKey(String id) => Key('columns.details.$id');

  /// The mark saying the column [id] is fixed.
  static Key fixedKey(String id) => Key('columns.fixed.$id');

  @override
  State<ColumnsScreen> createState() => _ColumnsScreenState();
}

class _ColumnsScreenState extends State<ColumnsScreen> {
  @override
  void initState() {
    super.initState();
    widget.columns.loadOnOpen();
    widget.categories.loadOnOpen();
  }

  bool get _mayChange => widget.project.mayChangeStructure;

  void _open(ProjectColumn column) => showDialog<void>(
    context: context,
    builder: (_) => ColumnDialog(column: column, columns: widget.columns, tables: widget.categories.tablesTicking(column.id)),
  );

  /// What removing [column] asks (G3): the tables it goes from and the entries whose values go, or that a fact stays on its entries; asked plainly when the API could
  /// not count.
  Future<String> _removeQuestion(ProjectColumn column, Words words) async {
    final use = await widget.columns.useOf(column);
    if (use.entries == ProjectColumns.uncounted) {
      return words.swipeQuestion;
    }
    return column.holds.isValue
        ? words.columnsRemoveValues.fill([column.name, '${use.tables}', '${use.entries}'])
        : words.columnsRemoveFact.fill([column.name, '${use.entries}']);
  }

  /// What a column's row says under its name: what it holds, a list with its choices, whether reports print it, and how many tables tick it.
  String _details(ProjectColumn column, Words words) => partsLine([
    column.holds == ColumnHolds.list && column.choices.isNotEmpty
        ? '${words.text(column.holds.wordKey)}: ${partsLine([for (final choice in column.choices) choice.name])}'
        : words.text(column.holds.wordKey),
    if (column.showInReports) words.columnsInReports,
    words.reportsTablesCount.fill(['${widget.categories.tablesTicking(column.id).length}']),
  ]);

  Widget _row(ProjectColumn column) {
    final words = Words.of(context);
    return SwipeToRemove(
      key: ColumnsScreen.rowKey(column.id),
      rowKey: ColumnsScreen.rowKey(column.id),
      mayRemove: _mayChange && !column.holds.isFixed,
      onRemove: () => widget.columns.delete(column),
      question: (words) => _removeQuestion(column, words),
      child: ListTile(
        key: ColumnsScreen.rowKey(column.id).body,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 0),
        leading: _mayChange ? DragHandle(key: ColumnsScreen.handleKey(column.id), index: widget.columns.all.indexOf(column)) : null,
        title: Text(column.name, key: ColumnsScreen.nameKey(column.id)),
        subtitle: Text(_details(column, words), key: ColumnsScreen.detailsKey(column.id)),
        trailing: column.holds.isFixed ? Text(words.columnsFixed, key: ColumnsScreen.fixedKey(column.id), style: TextStyle(color: AppColor.quiet.of(context))) : null,
        onTap: _mayChange ? () => _open(column) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: widget.categories,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: ScreenTitle(words.columnsTitle, subject: widget.project.name)),
        bottomNavigationBar: BottomButton.add(buttonKey: ColumnsScreen.addKey, label: words.columnsNew, onPressed: _mayChange ? () => _open(ProjectColumn.none()) : null),
        body: ApiListBody(
          list: widget.columns,
          emptyText: words.columnsEmpty,
          itemBuilder: _row,
          listOf: (rows) => ReorderableListView(
            padding: ApiListBody.padding,
            physics: ApiListBody.physics,
            buildDefaultDragHandles: false,
            header: _mayChange
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(words.columnsHint, key: ColumnsScreen.hintKey, style: Theme.of(context).textTheme.bodySmall),
                  )
                : null,
            onReorderItem: (from, to) => showRefusalOf(context, widget.columns.move(from, to)),
            children: rows,
          ),
        ),
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/app_color.dart';
import '../ui/screen_title.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'project_column.dart';
import 'project_columns.dart';

/// Columns, read only (UC-013, redix-api #196 R2, D3; redix-app #126): the project's columns in the one order of every table and of Add entry, each with «ثابت»
/// on the five every table ticks, what it holds - a list with its choices -, whether reports print it and how many tables tick it. The web sets them up.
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

  /// The row of the column [id].
  static Key rowKey(String id) => Key('columns.row.$id');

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

  String _details(ProjectColumn column, Words words) => partsLine([
    column.holds == ColumnHolds.list && column.choices.isNotEmpty
        ? '${words.text(column.holds.wordKey)}: ${partsLine([for (final choice in column.choices) choice.name])}'
        : words.text(column.holds.wordKey),
    if (column.showInReports) words.columnsInReports,
    words.reportsTablesCount.fill(['${widget.categories.tablesTicking(column.id)}']),
  ]);

  Widget _row(ProjectColumn column) {
    final words = Words.of(context);
    return ListTile(
      key: ColumnsScreen.rowKey(column.id),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 0),
      title: Text(column.name, key: ColumnsScreen.nameKey(column.id)),
      subtitle: Text(_details(column, words), key: ColumnsScreen.detailsKey(column.id)),
      trailing: column.holds.isFixed ? Text(words.columnsFixed, key: ColumnsScreen.fixedKey(column.id), style: TextStyle(color: AppColor.quiet.of(context))) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: widget.categories,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: ScreenTitle(words.columnsTitle, subject: widget.project.name)),
        body: ApiListBody(list: widget.columns, emptyText: words.columnsEmpty, itemBuilder: _row),
      ),
    );
  }
}

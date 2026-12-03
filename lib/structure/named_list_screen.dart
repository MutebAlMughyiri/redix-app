// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/bottom_button.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'named_list.dart';

/// A project's Column sets or Lists (redix-api #193, R9, R11): each one with what it holds, opening into its columns or its choices, renamed from its ⋮ and removed by a swipe
/// while nothing uses it, by whoever shapes the structure.
class NamedListScreen<T extends NamedRow> extends StatefulWidget {
  /// The screen of the [rows] of [project], each opening the route [openPathOf] gives.
  const NamedListScreen({super.key, required this.project, required this.rows, required this.openPathOf});

  /// The project they belong to.
  final Project project;

  /// The sets or the lists this screen shows and changes.
  final NamedList<T> rows;

  /// The route of what a row opens into.
  final String Function(T row) openPathOf;

  /// The route of the project's column sets.
  static const columnSetsPath = '/projects/:projectId/column-sets';

  /// The route of the project's lists.
  static const listsPath = '/projects/:projectId/lists';

  /// The route of the column sets of the project [projectId].
  static String columnSetsPathOf(String projectId) => '/projects/$projectId/column-sets';

  /// The route of the lists of the project [projectId].
  static String listsPathOf(String projectId) => '/projects/$projectId/lists';

  /// The button that adds one of [kind].
  static Key addKey(String kind) => Key('$kind.add');

  /// The row [id] of [kind].
  static Key rowKey(String kind, String id) => Key('$kind.row.$id');

  /// The ⋮ of the row [id] of [kind].
  static Key menuKey(String kind, String id) => Key('$kind.menu.$id');

  /// Rename, in the ⋮ of a row of [kind].
  static Key renameKey(String kind) => Key('$kind.rename');

  @override
  State<NamedListScreen<T>> createState() => _NamedListScreenState<T>();
}

class _NamedListScreenState<T extends NamedRow> extends State<NamedListScreen<T>> {
  @override
  void initState() {
    super.initState();
    widget.rows.loadOnOpen();
  }

  void _ask({required String title, required String saveLabel, String name = '', required Future<String> Function(String name) onSave}) => showDialog<void>(
    context: context,
    builder: (_) => OneFieldDialog(title: title, label: Words.of(context).text('${widget.rows.kind}.name'), saveLabel: saveLabel, name: name, onSave: onSave),
  );

  /// Opens [row], and on coming back reads the rows again, whose lines count what may have changed there.
  Future<void> _open(T row) async {
    await context.push(widget.openPathOf(row), extra: widget.project);
    await widget.rows.load();
  }

  Widget _row(T row) {
    final words = Words.of(context);
    final rows = widget.rows;
    final rowKey = NamedListScreen.rowKey(rows.kind, row.id);
    return SwipeToRemove(
      key: rowKey,
      rowKey: rowKey,
      mayRemove: widget.project.mayChangeStructure,
      onRemove: () => rows.delete(row),
      child: ListTile(
        key: rowKey.body,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
        title: Text(row.name, key: rowKey.title),
        subtitle: Text(row.lineIn(words), key: rowKey.subtitle),
        trailing: widget.project.mayChangeStructure
            ? rowMenu(NamedListScreen.menuKey(rows.kind, row.id), [
                rowMenuItem(
                  NamedListScreen.renameKey(rows.kind),
                  words.categoriesRename,
                  () => _ask(title: words.categoriesRename, saveLabel: words.categoriesSave, name: row.name, onSave: (name) => rows.rename(row, name)),
                ),
              ])
            : null,
        onTap: () => _open(row),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final rows = widget.rows;
    final newWord = words.text('${rows.kind}.new');
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.text('${rows.kind}.title'), subject: widget.project.name)),
      bottomNavigationBar: BottomButton.add(
        buttonKey: NamedListScreen.addKey(rows.kind),
        label: newWord,
        onPressed: widget.project.mayChangeStructure ? () => _ask(title: newWord, saveLabel: newWord, onSave: rows.add) : null,
      ),
      body: ApiListBody(list: rows, emptyText: words.columnsEmpty, itemBuilder: _row),
    );
  }
}

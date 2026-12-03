// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../format/parts_line.dart';
import '../projects/project.dart';
import '../suppliers/suppliers.dart';
import '../ui/row_menu.dart';
import '../ui/bottom_button.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_tables.dart';
import 'set_columns_screen.dart';
import 'table_dialog.dart';
import 'typed_table.dart';
import '../ui/drag_handle.dart';
import '../ui/api_list_body.dart';
import '../ui/list_search.dart';
import '../ui/search_scope.dart';
import '../ui/search_icons.dart';
import '../words/word_fill.dart';

/// An item's tables (redix-api #193, R22), in the order its sheet prints them, each with what it holds and its columns. Dragging a table moves it in the sheet; whoever shapes the
/// structure adds, changes and removes one, a contract's while they keep the settings too (D29).
class ItemTablesScreen extends StatefulWidget {
  /// The screen of the tables of the item [itemId] of [project], read and changed through [tables], on [sets] and with contractors among [suppliers]; the item itself comes from
  /// [categories].
  const ItemTablesScreen({super.key, required this.itemId, required this.project, required this.categories, required this.tables, required this.sets, required this.suppliers});

  /// The item whose tables these are.
  final String itemId;

  /// The project it belongs to.
  final Project project;

  /// The structure, for the item's name and side.
  final Categories categories;

  /// The item's tables.
  final ItemTables tables;

  /// The project's column sets.
  final ColumnSets sets;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  /// The screen's route.
  static const path = '/projects/:projectId/items/:itemId/tables';

  /// The route of the tables of the item [itemId] of the project [projectId].
  static String pathOf(String projectId, String itemId) => '/projects/$projectId/items/$itemId/tables';

  /// The line that says what the order means.
  static const hintKey = Key('tables.hint');

  /// The button that adds a table.
  static const addKey = Key('tables.add');

  /// The row of the table [id].
  static Key rowKey(String id) => Key('tables.row.$id');

  /// The handle that drags the table [id].
  static Key handleKey(String id) => Key('tables.handle.$id');

  /// The name of the table [id].
  static Key tableNameKey(String id) => Key('tables.name.$id');

  /// What the table [id] holds, and its columns.
  static Key detailsKey(String id) => Key('tables.details.$id');

  /// The ⋮ of the table [id] (redix-app #102: no pencil button).
  static Key menuKey(String id) => Key('tables.menu.$id');

  /// Edit, in a table's ⋮.
  static const editKey = Key('tables.edit');

  /// Its columns, in a table's ⋮.
  static const columnsKey = Key('tables.columns');

  /// Columns of its own, in a table's ⋮.
  static const ownColumnsKey = Key('tables.ownColumns');

  @override
  State<ItemTablesScreen> createState() => _ItemTablesScreenState();
}

class _ItemTablesScreenState extends State<ItemTablesScreen> {
  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
    widget.sets.loadOnOpen();
  }

  Item get _item => widget.categories.itemOf(widget.itemId);

  /// [change] once made, and what else counts the tables read again: the categories and the column sets.
  Future<String> _made(Future<String> change) async {
    final refusal = await change;
    await Future.wait([widget.categories.load(), widget.sets.load()]);
    return refusal;
  }

  void _ask(TypedTable table, {required String title, required String saveLabel, required Future<String> Function(TypedTable table) onSave}) => showDialog<void>(
    context: context,
    builder: (_) => TableDialog(
      title: title,
      saveLabel: saveLabel,
      table: table,
      item: _item,
      project: widget.project,
      sets: widget.sets,
      suppliers: widget.suppliers,
      onSave: (table) => _made(onSave(table)),
    ),
  );

  Widget _row(ItemTable table, int index) {
    final words = Words.of(context);
    final project = widget.project;
    final mayChange = project.mayChangeStructure;
    final mayKeep = table.kind != ItemTableKind.contract || project.mayManageSettings;
    return SwipeToRemove(
      key: ItemTablesScreen.rowKey(table.id),
      rowKey: ItemTablesScreen.rowKey(table.id),
      mayRemove: mayChange && mayKeep,
      onRemove: () => _made(widget.tables.delete(table)),
      child: ListTile(
        key: ItemTablesScreen.rowKey(table.id).body,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
        leading: mayChange ? DragHandle(key: ItemTablesScreen.handleKey(table.id), index: index) : null,
        title: Text(table.name, key: ItemTablesScreen.tableNameKey(table.id)),
        subtitle: Text(partsLine([table.lineIn(words), widget.sets.nameOf(table.setId)]), key: ItemTablesScreen.detailsKey(table.id)),
        trailing: rowMenu(ItemTablesScreen.menuKey(table.id), [
          rowMenuItem(ItemTablesScreen.columnsKey, words.tablesColumnsOf, () => context.push(SetColumnsScreen.pathOf(project.id, table.setId), extra: project)),
          if (mayChange) ...[
            rowMenuItem(
              ItemTablesScreen.editKey,
              words.columnsEdit,
              () => _ask(TypedTable.of(table), title: words.columnsEdit, saveLabel: words.categoriesSave, onSave: (typed) => widget.tables.edit(table, typed)),
              reason: mayKeep ? '' : words.permissionsManageSettings,
            ),
            rowMenuItem(ItemTablesScreen.ownColumnsKey, words.tablesOwn, () => showRefusalOf(context, _made(widget.tables.giveOwnColumns(table)))),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.tables, widget.categories, widget.sets]),
      builder: (context, _) => SearchScope(
        child: Scaffold(
          appBar: AppBar(title: ScreenTitle(words.categoriesTables, subject: _item.name), actions: const [SearchIcons()]),
          bottomNavigationBar: BottomButton.add(
            buttonKey: ItemTablesScreen.addKey,
            label: words.tablesAdd,
            onPressed: widget.project.mayChangeStructure
                ? () => _ask(TypedTable.first(widget.sets, _item.type), title: words.tablesAdd, saveLabel: words.tablesAdd, onSave: widget.tables.add)
                : null,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(words.categoriesTablesHint, key: ItemTablesScreen.hintKey, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Expanded(
                child: ApiListBody<ItemTable>(
                  list: widget.tables,
                  emptyText: words.categoriesNoTableMatch,
                  search: ListSearch(hint: words.commonSearchIn.fill([words.categoriesTables]), textOf: (table) => table.name),
                  itemBuilder: (table) => _row(table, widget.tables.all.indexOf(table)),
                  listOf: (rows) => ReorderableListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    buildDefaultDragHandles: false,
                    onReorderItem: (from, to) => showRefusalOf(context, widget.tables.move(from, to)),
                    children: rows,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../suppliers/suppliers.dart';
import '../ui/api_list_body.dart';
import '../ui/api_object_body.dart';
import '../ui/bottom_button.dart';
import '../ui/list_search.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../ui/search_icons.dart';
import '../ui/search_line.dart';
import '../ui/search_scope.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'add_item_dialog.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'item_row.dart';
import 'item_tables.dart';
import 'project_columns.dart';
import 'table_dialog.dart';

/// Items, as the web's page shows them (UC-012, redix-api #196 R1, R3, R5): each side of the report, its items under their main category in the report's order,
/// those standing alone together last; each item with its tables, a chip each opening its dialog, and New table for whoever shapes the structure. An item is
/// dragged among its category's; New item is gray for anyone else.
class ItemsScreen extends StatefulWidget {
  /// The screen of the items of [project] in [categories], their tables read through [tablesOf] ticking its [columns], a contract with one of its [suppliers].
  const ItemsScreen({super.key, required this.project, required this.categories, required this.columns, required this.suppliers, required this.tablesOf});

  /// The project.
  final Project project;

  /// Its structure.
  final Categories categories;

  /// Its columns, which a table ticks.
  final ProjectColumns columns;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  /// The tables of an item.
  final ItemTables Function(String itemId) tablesOf;

  /// The screen's route.
  static const path = '/projects/:projectId/items';

  /// The route of the items of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/items';

  /// New item.
  static const addKey = Key('items.add');

  /// The heading of a side: the revenue's when [isRevenue], the expenses' otherwise.
  static Key sideTitleKey({required bool isRevenue}) => Key('items.sideTitle.$isRevenue');

  /// The line of a side holding no item, or none a search keeps.
  static Key emptySideKey({required bool isRevenue}) => Key('items.empty.$isRevenue');

  /// The name of the main category [id] over its items; of those standing alone on a side when [id] is `alone.{isRevenue}`.
  static Key groupNameKey(String id) => Key('items.groupName.$id');

  /// The line of the main category [id] holding no item.
  static Key noItemsKey(String id) => Key('items.noItems.$id');

  /// The item [id] with its tables.
  static Key itemKey(String id) => Key('items.item.$id');

  /// The chip of the table [id], opening its dialog.
  static Key chipKey(String id) => Key('items.chip.$id');

  /// New table, under the item [id].
  static Key newTableKey(String id) => Key('items.newTable.$id');

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  var _typed = '';

  @override
  void initState() {
    super.initState();
    widget.categories.loadOnOpen();
    widget.columns.loadOnOpen();
  }

  bool get _mayChange => widget.project.mayChangeStructure;

  void _ask(Item item, String tableId) => TableDialog.ask(
    context,
    tableId: tableId,
    item: item,
    tables: widget.tablesOf(item.id),
    categories: widget.categories,
    project: widget.project,
    columns: widget.columns,
    suppliers: widget.suppliers,
  );

  /// The item at [index] of those it is dragged among, then its tables, a chip each, a contract's gray for whoever does not keep the settings (D29), and New table.
  Widget _item(Item item, int index, Words words, {bool moves = true}) {
    final project = widget.project;
    return Card.outlined(
      key: ItemsScreen.itemKey(item.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ItemRow(key: CategoriesScreen.itemKey(item.id), item: item, index: index, project: project, categories: widget.categories, moves: moves),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final table in item.tables)
                  ActionChip(
                    key: ItemsScreen.chipKey(table.id),
                    label: Text(table.name, key: ItemsScreen.chipKey(table.id).label),
                    onPressed: _mayChange && (table.kind != ItemTableKind.contract || project.mayManageSettings) ? () => _ask(item, table.id) : null,
                  ),
                if (_mayChange)
                  ActionChip(
                    key: ItemsScreen.newTableKey(item.id),
                    avatar: Icon(Icons.add, key: ItemsScreen.newTableKey(item.id).icon),
                    label: Text(words.tablesNew, key: ItemsScreen.newTableKey(item.id).label),
                    onPressed: () => _ask(item, ''),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A group's heading: a main category's name, or what those standing alone are called.
  Widget _heading(String id, String name) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(name, key: ItemsScreen.groupNameKey(id), style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );

  /// A side: its title, then each main category's items under its name, dragged into their order, and those standing alone; or that it has none.
  List<Widget> _side(String title, Words words, {required bool isRevenue}) {
    bool kept(Item item) => ListSearch.matchesText(item.name, _typed);
    final lines = widget.categories.ofSide(isRevenue: isRevenue);
    final categories = [for (final line in lines) if (!line.standsAlone) line];
    final alone = [for (final line in lines) if (line.standsAlone && kept(line.items.single)) line.items.single];
    final shown = [for (final line in lines) ...line.items.where(kept)];
    return [
      SliverToBoxAdapter(child: Text(title, key: ItemsScreen.sideTitleKey(isRevenue: isRevenue), style: Theme.of(context).textTheme.titleMedium)),
      if (shown.isEmpty && (_typed.trim().isNotEmpty || categories.isEmpty))
        SliverToBoxAdapter(child: Text(words.categoriesEmpty, key: ItemsScreen.emptySideKey(isRevenue: isRevenue))),
      for (final category in categories) ...[
        _heading(category.id, category.name),
        if (category.items.isEmpty) SliverToBoxAdapter(child: Text(words.categoriesNoItems, key: ItemsScreen.noItemsKey(category.id))),
        SliverReorderableList(
          itemCount: category.items.length,
          onReorderItem: (from, to) => showRefusalOf(context, widget.categories.moveItem(category, from, to)),
          itemBuilder: (_, index) {
            final item = category.items[index];
            return kept(item) ? _item(item, index, words) : SizedBox.shrink(key: ItemsScreen.itemKey(item.id));
          },
        ),
      ],
      if (alone.isNotEmpty) ...[
        _heading('alone.$isRevenue', words.categoriesStandsAlone),
        SliverList.list(children: [for (final item in alone) _item(item, 0, words, moves: false)]),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final categories = widget.categories;
    return SearchScope(
      onTyped: (typed) => setState(() => _typed = typed),
      child: Scaffold(
        appBar: AppBar(title: ScreenTitle(words.categoriesItems, subject: widget.project.name), actions: const [SearchIcons()]),
        bottomNavigationBar: BottomButton.add(
          buttonKey: ItemsScreen.addKey,
          label: words.itemsNew,
          onPressed: _mayChange ? () => showDialog<void>(context: context, builder: (_) => AddItemDialog(categories: categories)) : null,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchLine(hint: words.commonSearchIn.fill([words.categoriesItems])),
            Expanded(
              child: ApiObjectBody(
                object: categories,
                builder: (_) => RefreshIndicator(
                  onRefresh: categories.load,
                  child: ListNarrowed(
                    isNarrowed: _typed.trim().isNotEmpty,
                    child: CustomScrollView(
                      physics: ApiListBody.physics,
                      slivers: [
                        for (final isRevenue in [false, true])
                          SliverPadding(
                            padding: ApiListBody.padding,
                            sliver: SliverMainAxisGroup(
                              slivers: _side(isRevenue ? words.categoriesSideRevenue : words.categoriesSideExpenses, words, isRevenue: isRevenue),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

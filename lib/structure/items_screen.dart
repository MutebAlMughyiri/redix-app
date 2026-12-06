// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/api_object_body.dart';
import '../ui/list_search.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../ui/search_icons.dart';
import '../ui/search_line.dart';
import '../ui/search_scope.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'item_row.dart';

/// Items, read only (UC-012, redix-api #196 R1, R3, R5; redix-app #126): each side of the report, its items under their main category in the report's order, those
/// standing alone together last; each item with a chip per table. The web sets them up.
class ItemsScreen extends StatefulWidget {
  /// The screen of the items of [project] in [categories].
  const ItemsScreen({super.key, required this.project, required this.categories});

  /// The project.
  final Project project;

  /// Its structure.
  final Categories categories;

  /// The screen's route.
  static const path = '/projects/:projectId/items';

  /// The route of the items of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/items';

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

  /// The chip of the table [id].
  static Key chipKey(String id) => Key('items.chip.$id');

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  var _typed = '';

  @override
  void initState() {
    super.initState();
    widget.categories.loadOnOpen();
  }

  /// The item, then its tables, a chip each.
  Widget _item(Item item) => Card.outlined(
    key: ItemsScreen.itemKey(item.id),
    margin: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ItemRow(key: CategoriesScreen.itemKey(item.id), item: item),
        if (item.tables.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [for (final table in item.tables) Chip(key: ItemsScreen.chipKey(table.id), label: Text(table.name, key: ItemsScreen.chipKey(table.id).label))],
            ),
          ),
      ],
    ),
  );

  /// A group's heading: a main category's name, or what those standing alone are called.
  Widget _heading(String id, String name) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(name, key: ItemsScreen.groupNameKey(id), style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );

  /// A side: its title, then each main category's items under its name, in their order, and those standing alone; or that it has none.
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
        SliverList.list(children: [for (final item in category.items) if (kept(item)) _item(item)]),
      ],
      if (alone.isNotEmpty) ...[
        _heading('alone.$isRevenue', words.categoriesStandsAlone),
        SliverList.list(children: [for (final item in alone) _item(item)]),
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
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchLine(hint: words.commonSearchIn.fill([words.categoriesItems])),
            Expanded(
              child: ApiObjectBody(
                object: categories,
                builder: (_) => RefreshIndicator(
                  onRefresh: categories.load,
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
          ],
        ),
      ),
    );
  }
}

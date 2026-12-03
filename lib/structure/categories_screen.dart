// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/api_object_body.dart';
import '../ui/bottom_button.dart';
import '../ui/list_search.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import '../ui/search_icons.dart';
import '../ui/search_line.dart';
import '../ui/search_scope.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'add_category_dialog.dart';
import 'add_item_dialog.dart';
import 'categories.dart';
import 'category.dart';
import 'category_card.dart';
import 'column_sets.dart';

/// The lines of a project's summary (UC-012, redix-api #193, R18, R19): its expenses then its revenue, each side's categories with their items and the items standing alone.
/// Whoever shapes the structure adds, renames, drags, moves and disables them, and deletes a category that holds none.
class CategoriesScreen extends StatefulWidget {
  /// The screen, showing and changing the [categories] of [project], whose items point at its [sets].
  const CategoriesScreen({super.key, required this.categories, required this.sets, required this.project});

  /// The categories this screen shows and changes.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  /// The project they belong to.
  final Project project;

  /// The screen's route.
  static const path = '/projects/:projectId/categories';

  /// The route of the categories of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/categories';

  /// The line that says dragging sets the order of the report.
  static const hintKey = Key('categories.hint');

  /// The button that adds a category.
  static const addCategoryKey = Key('categories.add');

  /// The button that adds an item standing alone.
  static const addStandingItemKey = Key('categories.addStandingItem');

  /// The heading of a side: the revenue's when [isRevenue], the expenses' otherwise.
  static Key sideTitleKey({required bool isRevenue}) => Key('categories.sideTitle.$isRevenue');

  /// The line of a side holding nothing, or nothing a search keeps.
  static Key emptySideKey({required bool isRevenue}) => Key('categories.empty.$isRevenue');

  /// Rename, in an item's menu.
  static const renameItemKey = Key('categories.renameItem');

  /// Change type, in an item's menu.
  static const changeTypeKey = Key('categories.changeType');

  /// Main category, in an item's menu.
  static const moveItemKey = Key('categories.moveItem');

  /// Column sets, in an item's menu.
  static const itemSetsKey = Key('categories.itemSets');

  /// The columns of an item's tables, or of its contracts when [ofContracts], in its menu.
  static Key columnsKey({required bool ofContracts}) => Key('categories.columns.$ofContracts');

  /// Its own columns, of an item's tables or of its contracts when [ofContracts], in its menu.
  static Key ownColumnsKey({required bool ofContracts}) => Key('categories.ownColumns.$ofContracts');

  /// The check of whether an item's sheet calculates each table's percentage.
  static const tablePercentagesKey = Key('categories.tablePercentages');

  /// Subgroups, in an item's menu.
  static const tablesKey = Key('categories.tables');

  /// Disable, in an item's menu.
  static const disableItemKey = Key('categories.disableItem');

  /// Enable, in an item's menu.
  static const enableItemKey = Key('categories.enableItem');

  /// The choice of [type], in the Add item dialog.
  static Key itemTypeKey(ItemType type) => Key('categories.itemType.${type.name}');

  /// The choice of an item's side: revenue when [isRevenue], expenses otherwise.
  static Key sideKey({required bool isRevenue}) => Key('categories.side.$isRevenue');

  /// The choice of the set of an item's tables, or of its contracts when [ofContracts], in the item dialogs.
  static Key setKey({required bool ofContracts}) => Key('categories.set.$ofContracts');

  /// The set [id] among those choices.
  static Key setOptionKey(String id, {required bool ofContracts}) => Key('categories.set.$ofContracts.$id');

  /// The choice of the category an item is in.
  static const categoryChoiceKey = Key('categories.category');

  /// The category [id] among those choices; an empty one stands the item alone.
  static Key categoryOptionKey(String id) => Key('categories.category.$id');

  /// The card of the category [id].
  static Key cardKey(String id) => Key('categories.card.$id');

  /// The tile of the category [id], which opens and closes it.
  static Key categoryTileKey(String id) => Key('categories.tile.$id');

  /// The handle that drags the category [id].
  static Key categoryHandleKey(String id) => Key('categories.handle.$id');

  /// The name of the category [id].
  static Key categoryNameKey(String id) => Key('categories.name.$id');

  /// How many items the category [id] holds, or that it is disabled.
  static Key categoryDetailsKey(String id) => Key('categories.details.$id');

  /// The button that adds an item to the category [id].
  static Key addItemKey(String id) => Key('categories.addItem.$id');

  /// The button that renames the category [id].
  static Key renameCategoryKey(String id) => Key('categories.rename.$id');

  /// The ⋮ menu of the category [id], holding its rename and disable or enable (the owner, 9 Nov 2026).
  static Key categoryMenuKey(String id) => Key('categories.categoryMenu.$id');

  /// The button that disables the category [id].
  static Key disableCategoryKey(String id) => Key('categories.disable.$id');

  /// The button that enables the category [id].
  static Key enableCategoryKey(String id) => Key('categories.enable.$id');

  /// The line of a category [id] with no items.
  static Key noItemsKey(String id) => Key('categories.noItems.$id');

  /// The row of the item [id].
  static Key itemKey(String id) => Key('categories.item.$id');

  /// The handle that drags the item [id].
  static Key itemHandleKey(String id) => Key('categories.itemHandle.$id');

  /// The name of the item [id].
  static Key itemNameKey(String id) => Key('categories.itemName.$id');

  /// The type of the item [id], or that it is disabled.
  static Key itemDetailsKey(String id) => Key('categories.itemDetails.$id');

  /// The menu of the item [id].
  static Key itemMenuKey(String id) => Key('categories.itemMenu.$id');

  /// The row saying the category [id] has no items.
  static Key noItemsRowKey(String id) => Key('categories.noItemsRow.$id');

  /// The heading over the side, in the dialogs.
  static const sideHeadingKey = Key('categories.sideHeading');

  /// The heading over the item types, in the item dialogs.
  static const typeHeadingKey = Key('categories.typeHeading');

  /// The choice of a side: expenses or revenue.
  static const sideChoiceKey = Key('categories.sideChoice');

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _typed = '';

  @override
  void initState() {
    super.initState();
    widget.categories.loadOnOpen();
    widget.sets.loadOnOpen();
  }

  void _ask(Widget dialog) => showDialog<void>(context: context, builder: (_) => dialog);

  /// What a search of [line] reads: its name and its items'.
  static String _textOf(Category line) => partsLine([line.name, for (final item in line.items) item.name]);

  /// A side: its [title], then its lines, dragged into the order its summary lists them, or that there is none.
  List<Widget> _side(String title, {required bool isRevenue}) {
    final categories = widget.categories;
    final lines = [for (final line in categories.ofSide(isRevenue: isRevenue)) if (ListSearch.matchesText(_textOf(line), _typed)) line];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(title, key: CategoriesScreen.sideTitleKey(isRevenue: isRevenue), style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      if (lines.isEmpty) SliverToBoxAdapter(child: Text(Words.of(context).categoriesEmpty, key: CategoriesScreen.emptySideKey(isRevenue: isRevenue))),
      SliverReorderableList(
        itemCount: lines.length,
        onReorderItem: (from, to) => showRefusalOf(context, categories.moveLine(from, to, isRevenue: isRevenue)),
        itemBuilder: (_, index) => CategoryCard(
          key: CategoriesScreen.cardKey(lines[index].id),
          category: lines[index],
          index: index,
          project: widget.project,
          categories: categories,
          sets: widget.sets,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final categories = widget.categories;
    final mayChange = widget.project.mayChangeStructure;
    return SearchScope(
      onTyped: (typed) => setState(() => _typed = typed),
      child: Scaffold(
        appBar: AppBar(title: ScreenTitle(words.categoriesTitle, subject: widget.project.name), actions: const [SearchIcons()]),
        bottomNavigationBar: BottomButton.add(
          buttonKey: CategoriesScreen.addCategoryKey,
          label: words.categoriesNew,
          onPressed: mayChange ? () => _ask(AddCategoryDialog(categories: categories)) : null,
          second: BottomAction(
            key: CategoriesScreen.addStandingItemKey,
            label: words.categoriesAddItem,
            onPressed: mayChange ? () => _ask(AddItemDialog(categoryId: '', type: ItemType.both, categories: categories, sets: widget.sets)) : null,
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mayChange)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(words.categoriesHint, key: CategoriesScreen.hintKey, style: Theme.of(context).textTheme.bodySmall),
              ),
            SearchLine(hint: words.commonSearchIn.fill([words.categoriesTitle])),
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
                        for (final side in [
                          _side(words.categoriesSideExpenses, isRevenue: false),
                          _side(words.categoriesSideRevenue, isRevenue: true),
                        ])
                          SliverPadding(padding: ApiListBody.padding, sliver: SliverMainAxisGroup(slivers: side)),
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

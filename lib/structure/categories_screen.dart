// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/api_object_body.dart';
import '../ui/list_search.dart';
import '../ui/screen_title.dart';
import '../ui/search_icons.dart';
import '../ui/search_line.dart';
import '../ui/search_scope.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'category.dart';
import 'category_card.dart';

/// Main categories, read only (UC-012, redix-api #196 R4, G12; redix-app #126): the lines of a project's summary, its expenses then its revenue, each side's main
/// categories with how many items each holds, and the items standing alone, which the report prints as lines of their own. The web sets them up; the items are on
/// Items.
class CategoriesScreen extends StatefulWidget {
  /// The screen, showing the [categories] of [project].
  const CategoriesScreen({super.key, required this.categories, required this.project});

  /// The categories this screen shows.
  final Categories categories;

  /// The project they belong to.
  final Project project;

  /// The screen's route.
  static const path = '/projects/:projectId/categories';

  /// The route of the categories of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/categories';



  /// The heading of a side: the revenue's when [isRevenue], the expenses' otherwise.
  static Key sideTitleKey({required bool isRevenue}) => Key('categories.sideTitle.$isRevenue');

  /// The line of a side holding nothing, or nothing a search keeps.
  static Key emptySideKey({required bool isRevenue}) => Key('categories.empty.$isRevenue');











  /// The card of the category [id].
  static Key cardKey(String id) => Key('categories.card.$id');

  /// The tile of the category [id], which opens and closes it.
  static Key categoryTileKey(String id) => Key('categories.tile.$id');


  /// The name of the category [id].
  static Key categoryNameKey(String id) => Key('categories.name.$id');

  /// How many items the category [id] holds, or that it is disabled.
  static Key categoryDetailsKey(String id) => Key('categories.details.$id');





  /// The row of the item [id].
  static Key itemKey(String id) => Key('categories.item.$id');


  /// The name of the item [id].
  static Key itemNameKey(String id) => Key('categories.itemName.$id');

  /// How many tables the item [id] has, or that it is disabled.
  static Key itemDetailsKey(String id) => Key('categories.itemDetails.$id');




  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _typed = '';

  @override
  void initState() {
    super.initState();
    widget.categories.loadOnOpen();
  }

  /// What a search of [line] reads: its name and its items'.
  static String _textOf(Category line) => partsLine([line.name, for (final item in line.items) item.name]);

  /// A side: its [title], then its lines in the order its summary lists them, or that there is none.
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
      SliverList.list(children: [for (final line in lines) CategoryCard(key: CategoriesScreen.cardKey(line.id), category: line)]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final categories = widget.categories;
    return SearchScope(
      onTyped: (typed) => setState(() => _typed = typed),
      child: Scaffold(
        appBar: AppBar(title: ScreenTitle(words.categoriesTitle, subject: widget.project.name), actions: const [SearchIcons()]),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchLine(hint: words.commonSearchIn.fill([words.categoriesTitle])),
            Expanded(
              child: ApiObjectBody(
                object: categories,
                builder: (_) => RefreshIndicator(
                  onRefresh: categories.load,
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
          ],
        ),
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../suppliers/suppliers.dart';
import '../ui/app_color.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'add_item_dialog.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'column_sets.dart';
import 'item_row.dart';

/// One line of a side (redix-api #193, R19). A category is its name, how many items it holds or that it is disabled, and a handle to drag it; opened, it shows what can be done to
/// it, and its items; a swipe removes it, which the API refuses while it holds an item. An item standing alone is its row.
class CategoryCard extends StatelessWidget {
  /// The card of [category], at [index] of its side, in [project], changed through [categories], a new item of it on [sets] and with contractors among
  /// [suppliers].
  const CategoryCard({super.key, required this.category, required this.index, required this.project, required this.categories, required this.sets, required this.suppliers});

  /// The line this card shows.
  final Category category;

  /// Its place in its side, for dragging.
  final int index;

  /// The project it belongs to.
  final Project project;

  /// The way to change it.
  final Categories categories;

  /// The project's column sets.
  final ColumnSets sets;

  /// The register a contractor comes from.
  final Suppliers suppliers;

  void _askForName(BuildContext context) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.categoriesRename,
        label: words.categoriesCategoryName,
        saveLabel: words.categoriesSave,
        name: category.name,
        onSave: (name) => categories.renameCategory(category, name),
      ),
    );
  }

  Widget _actions(BuildContext context) {
    final words = Words.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            key: CategoriesScreen.addItemKey(category.id),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AddItemDialog(
                categoryId: category.id,
                isRevenue: category.isRevenue,
                project: project,
                categories: categories,
                sets: sets,
                suppliers: suppliers,
              ),
            ),
            child: Text(words.categoriesAddItem, key: CategoriesScreen.addItemKey(category.id).label),
          ),
          rowMenu(CategoriesScreen.categoryMenuKey(category.id), [
            rowMenuItem(CategoriesScreen.renameCategoryKey(category.id), words.categoriesRename, () => _askForName(context)),
            if (category.isActive)
              rowMenuItem(CategoriesScreen.disableCategoryKey(category.id), words.categoriesDisable, () => showRefusalOf(context, categories.disableCategory(category)))
            else
              rowMenuItem(CategoriesScreen.enableCategoryKey(category.id), words.categoriesEnable, () => showRefusalOf(context, categories.enableCategory(category))),
          ]),
        ],
      ),
    );
  }

  Widget _item(Item item, int itemIndex) => ItemRow(key: CategoriesScreen.itemKey(item.id), item: item, index: itemIndex, project: project, categories: categories);

  Widget _category(BuildContext context) {
    final words = Words.of(context);
    final mayChange = project.mayChangeStructure;
    return ExpansionTile(
      key: CategoriesScreen.categoryTileKey(category.id),
      shape: const Border(),
      leading: mayChange ? DragHandle(key: CategoriesScreen.categoryHandleKey(category.id), index: index) : null,
      title: Text(
        category.name,
        key: CategoriesScreen.categoryNameKey(category.id),
        style: TextStyle(fontWeight: FontWeight.w700, color: category.isActive ? null : AppColor.quiet.of(context)),
      ),
      subtitle: Text(
        category.isActive ? '${words.categoriesItems}: ${category.items.length}' : words.categoriesDisabled,
        key: CategoriesScreen.categoryDetailsKey(category.id),
      ),
      children: [
        if (mayChange) _actions(context),
        if (category.items.isEmpty) ListTile(key: CategoriesScreen.noItemsRowKey(category.id), dense: true, title: Text(words.categoriesNoItems, key: CategoriesScreen.noItemsKey(category.id))),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => showRefusalOf(context, categories.moveItem(category, from, to)),
          children: [for (final (itemIndex, item) in category.items.indexed) _item(item, itemIndex)],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => SwipeToRemove(
    rowKey: CategoriesScreen.cardKey(category.id),
    mayRemove: project.mayChangeStructure && !category.standsAlone,
    onRemove: () => categories.deleteCategory(category),
    child: category.standsAlone ? _item(category.items.single, index) : _category(context),
  );
}

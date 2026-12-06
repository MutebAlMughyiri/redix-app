// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../ui/app_color.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/row_menu.dart';
import '../ui/swipe_to_remove.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'item_row.dart';

/// One line of Main categories, as the web's page shows it (redix-api #196 R4, G12): a main category, its name strong, how many items it holds or that it is
/// disabled, a handle to drag it, and a menu renaming, disabling or enabling it; a swipe removes it, which the API refuses while it holds an item. An item standing
/// alone is its row, which the report prints as a line of its own.
class CategoryCard extends StatelessWidget {
  /// The line of [category], at [index] of its side, in [project], changed through [categories].
  const CategoryCard({super.key, required this.category, required this.index, required this.project, required this.categories});

  /// The line this card shows.
  final Category category;

  /// Its place in its side, for dragging.
  final int index;

  /// The project it belongs to.
  final Project project;

  /// The way to change it.
  final Categories categories;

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

  Widget _category(BuildContext context) {
    final words = Words.of(context);
    final mayChange = project.mayChangeStructure;
    return ListTile(
      key: CategoriesScreen.categoryTileKey(category.id),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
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
      trailing: mayChange
          ? rowMenu(CategoriesScreen.categoryMenuKey(category.id), [
              rowMenuItem(CategoriesScreen.renameCategoryKey(category.id), words.categoriesRename, () => _askForName(context)),
              if (category.isActive)
                rowMenuItem(CategoriesScreen.disableCategoryKey(category.id), words.categoriesDisable, () => showRefusalOf(context, categories.disableCategory(category)))
              else
                rowMenuItem(CategoriesScreen.enableCategoryKey(category.id), words.categoriesEnable, () => showRefusalOf(context, categories.enableCategory(category))),
            ])
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => SwipeToRemove(
    rowKey: CategoriesScreen.cardKey(category.id),
    mayRemove: project.mayChangeStructure && !category.standsAlone,
    onRemove: () => categories.deleteCategory(category),
    child: category.standsAlone
        ? ItemRow(key: CategoriesScreen.itemKey(category.items.single.id), item: category.items.single, index: index, project: project, categories: categories)
        : _category(context),
  );
}

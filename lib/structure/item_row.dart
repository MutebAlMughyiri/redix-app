// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../ui/app_color.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'categories.dart';
import 'categories_screen.dart';
import 'category.dart';
import 'change_item_side_dialog.dart';
import 'item_category_dialog.dart';
import 'item_tables_screen.dart';

/// One item, under its category or standing alone: its name and how many tables it has, or that it is disabled, a handle to drag it where it [moves], and, for whoever
/// shapes the structure, a menu of what can be done to it.
class ItemRow extends StatelessWidget {
  /// The row of [item], at [index] among the rows it is dragged among unless it [moves] nowhere, in [project], changed through [categories].
  const ItemRow({super.key, required this.item, required this.index, required this.project, required this.categories, this.moves = true});

  /// The item this row shows.
  final Item item;

  /// Its place among the rows it is dragged among.
  final int index;

  /// The project it belongs to.
  final Project project;

  /// The way to change it.
  final Categories categories;

  /// False where it is not dragged, as among Items' items standing alone, whose order is that of the lines.
  final bool moves;

  void _askForName(BuildContext context) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.categoriesRename,
        label: words.categoriesItemName,
        saveLabel: words.categoriesSave,
        name: item.name,
        onSave: (name) => categories.renameItem(item, name),
      ),
    );
  }

  /// What whoever shapes the structure can do to it.
  List<PopupMenuEntry<VoidCallback>> _changes(BuildContext context, Words words) {
    void ask(Widget dialog) => showDialog<void>(context: context, builder: (_) => dialog);
    return [
      rowMenuItem(CategoriesScreen.renameItemKey, words.categoriesRename, () => _askForName(context)),
      rowMenuItem(CategoriesScreen.tablesKey, words.categoriesTables, () => context.push(ItemTablesScreen.pathOf(project.id, item.id), extra: project)),
      rowMenuItem(CategoriesScreen.changeSideKey, words.categoriesChangeSide, () => ask(ChangeItemSideDialog(item: item, categories: categories))),
      rowMenuItem(CategoriesScreen.moveItemKey, words.categoriesMainCategory, () => ask(ItemCategoryDialog(item: item, categories: categories))),
      CheckedPopupMenuItem(
        key: CategoriesScreen.tablePercentagesKey,
        value: () => showRefusalOf(context, categories.setTablePercentages(item, !item.showsTablePercentages)),
        checked: item.showsTablePercentages,
        child: Text(words.categoriesTablePercentages, key: CategoriesScreen.tablePercentagesKey.label),
      ),
      if (item.isActive)
        rowMenuItem(CategoriesScreen.disableItemKey, words.categoriesDisable, () => showRefusalOf(context, categories.disableItem(item)))
      else
        rowMenuItem(CategoriesScreen.enableItemKey, words.categoriesEnable, () => showRefusalOf(context, categories.enableItem(item))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final mayChange = project.mayChangeStructure;
    return ListTile(
      key: CategoriesScreen.itemKey(item.id).body,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
      leading: mayChange && moves ? DragHandle(key: CategoriesScreen.itemHandleKey(item.id), index: index) : null,
      title: Text(
        item.name,
        key: CategoriesScreen.itemNameKey(item.id),
        style: AppColor.quiet.textUnless(context, item.isActive),
      ),
      subtitle: Text(item.isActive ? words.reportsTablesCount.fill(['${item.tables.length}']) : words.categoriesDisabled, key: CategoriesScreen.itemDetailsKey(item.id)),
      trailing: mayChange ? rowMenu(CategoriesScreen.itemMenuKey(item.id), _changes(context, words)) : null,
    );
  }
}

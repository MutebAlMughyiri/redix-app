// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../structure/categories_screen.dart';
import '../ui/one_field_dialog.dart';
import '../ui/row_menu.dart';
import '../ui/swipe_to_remove.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'template.dart';
import 'templates.dart';
import 'templates_screen.dart';

/// One template: its name and counts, opened on the structure's screens with a tap; the user's own is renamed from its menu and deleted by a swipe,
/// which asks in the template's own words (redix-api #111 R5).
class TemplateRow extends StatelessWidget {
  /// The row of [template], changed through [templates].
  const TemplateRow({super.key, required this.template, required this.templates});

  /// The template this row shows.
  final Template template;

  /// The way to change it.
  final Templates templates;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final rowKey = TemplatesScreen.rowKey(template.id);
    return SwipeToRemove(
      rowKey: rowKey,
      mayRemove: !template.isDefault,
      onRemove: () => templates.delete(template),
      question: (words) async => words.templatesDeleteQuestion.fill([template.name]),
      child: ListTile(
        key: rowKey,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 0),
        title: Text(template.isDefault ? words.templatesDefault : template.name, key: TemplatesScreen.nameKey(template.id)),
        subtitle: Text(words.templatesCounts.fill(['${template.categories}', '${template.items}']), key: TemplatesScreen.countsKey(template.id)),
        onTap: () => context.push(CategoriesScreen.pathOf(template.id), extra: template.asProject),
        trailing: template.isDefault
            ? null
            : rowMenu(TemplatesScreen.menuKey(template.id), [
                rowMenuItem(
                  TemplatesScreen.renameKey,
                  words.templatesRename,
                  () => showDialog<void>(
                    context: context,
                    builder: (_) => OneFieldDialog(
                      title: words.templatesRename,
                      label: words.templatesName,
                      saveLabel: words.templatesRename,
                      name: template.name,
                      onSave: (name) => templates.rename(template, name),
                    ),
                  ),
                ),
              ]),
      ),
    );
  }
}

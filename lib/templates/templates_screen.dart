// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/api_list_body.dart';
import '../ui/one_field_dialog.dart';
import '../ui/screen_title.dart';
import '../ui/title_bar_add.dart';
import '../words/words.dart';
import 'template_row.dart';
import 'templates.dart';

/// The templates a new project's tables come from (redix-api #111), from Shared settings: the default, everyone's, then the user's own, each opened
/// on the structure's screens; their own are added, renamed and deleted here (R2, R5, R8).
class TemplatesScreen extends StatefulWidget {
  /// The screen of [templates].
  const TemplatesScreen({super.key, required this.templates});

  /// The templates this screen shows and changes.
  final Templates templates;

  /// The screen's route.
  static const path = '/templates';

  /// The button that makes a new template from the default.
  static const addKey = Key('templates.add');

  /// Rename, in a template's menu.
  static const renameKey = Key('templates.rename');

  /// The row of the template [id].
  static Key rowKey(String id) => Key('templates.row.$id');

  /// The name of the template [id].
  static Key nameKey(String id) => Key('templates.name.$id');

  /// The line counting the template [id]'s categories and items.
  static Key countsKey(String id) => Key('templates.counts.$id');

  /// The menu of the template [id].
  static Key menuKey(String id) => Key('templates.menu.$id');

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  @override
  void initState() {
    super.initState();
    widget.templates.loadOnOpen();
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final templates = widget.templates;
    return Scaffold(
      appBar: AppBar(
        title: Text(words.templatesTitle, key: ScreenTitle.titleKey),
        actions: [
          TitleBarAdd(
            buttonKey: TemplatesScreen.addKey,
            tooltip: words.templatesNew,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => OneFieldDialog(title: words.templatesNew, label: words.templatesName, saveLabel: words.templatesNew, onSave: templates.add),
            ),
          ),
        ],
      ),
      body: ApiListBody(
        list: templates,
        emptyText: words.templatesEmpty,
        listOf: (rows) => ListView(padding: ApiListBody.padding, physics: ApiListBody.physics, children: rows),
        itemBuilder: (template) => TemplateRow(template: template, templates: templates),
      ),
    );
  }
}

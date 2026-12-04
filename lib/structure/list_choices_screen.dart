// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/project.dart';
import '../ui/api_list_body.dart';
import '../ui/api_object_body.dart';
import '../ui/app_color.dart';
import '../ui/bottom_button.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/row_menu.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'project_list.dart';
import 'project_lists.dart';

/// The choices of one of a project's lists (redix-api #193, R9): added, renamed, dragged into order, stopped and offered again. None is deleted, since entries hold
/// what they chose (D4).
class ListChoicesScreen extends StatefulWidget {
  /// The screen of the list [listId] of [project], one of its [lists].
  const ListChoicesScreen({super.key, required this.project, required this.listId, required this.lists});

  /// The project the list belongs to.
  final Project project;

  /// The list.
  final String listId;

  /// The project's lists.
  final ProjectLists lists;

  /// The screen's route.
  static const path = '/projects/:projectId/lists/:listId';

  /// The route of the choices of the list [listId] of the project [projectId].
  static String pathOf(String projectId, String listId) => '/projects/$projectId/lists/$listId';

  /// The button that adds a choice.
  static const addKey = Key('choices.add');

  /// The line of a list with no choice.
  static const emptyKey = Key('choices.empty');

  /// The choice [id].
  static Key rowKey(String id) => Key('choices.row.$id');

  /// The handle that drags the choice [id].
  static Key handleKey(String id) => Key('choices.handle.$id');

  /// The ⋮ of the choice [id].
  static Key menuKey(String id) => Key('choices.menu.$id');

  /// Edit, in a choice's ⋮.
  static const editKey = Key('choices.edit');

  /// Stop, in a choice's ⋮.
  static const stopKey = Key('choices.stop');

  /// Offer again, in a stopped choice's ⋮.
  static const offerKey = Key('choices.offer');

  @override
  State<ListChoicesScreen> createState() => _ListChoicesScreenState();
}

class _ListChoicesScreenState extends State<ListChoicesScreen> {
  @override
  void initState() {
    super.initState();
    widget.lists.loadOnOpen();
  }

  Widget _row(ProjectList list, int index) {
    final words = Words.of(context);
    final choice = list.choices[index];
    final rowKey = ListChoicesScreen.rowKey(choice.id);
    final mayChange = widget.project.mayChangeStructure;
    return Card.outlined(
      key: rowKey.card,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: rowKey,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 4, 0),
        leading: mayChange ? DragHandle(key: ListChoicesScreen.handleKey(choice.id), index: index) : null,
        title: Text(choice.name, key: rowKey.title, style: AppColor.quiet.textUnless(context, choice.isOffered)),
        subtitle: choice.isOffered ? null : Text(words.listsStopped, key: rowKey.subtitle),
        trailing: mayChange
            ? rowMenu(ListChoicesScreen.menuKey(choice.id), [
                rowMenuItem(ListChoicesScreen.editKey, words.entriesEdit, () => _ask(words.entriesEdit, words.columnsSave, (name) => widget.lists.renameChoice(list, choice, name), name: choice.name)),
                if (choice.isOffered)
                  rowMenuItem(ListChoicesScreen.stopKey, words.listsStop, () => showRefusalOf(context, widget.lists.offerChoice(list, choice, isOffered: false)))
                else
                  rowMenuItem(ListChoicesScreen.offerKey, words.listsOffer, () => showRefusalOf(context, widget.lists.offerChoice(list, choice, isOffered: true))),
              ])
            : null,
      ),
    );
  }

  void _ask(String title, String saveLabel, Future<String> Function(String name) onSave, {String name = ''}) => showDialog<void>(
    context: context,
    builder: (_) => OneFieldDialog(title: title, label: Words.of(context).listsChoiceName, saveLabel: saveLabel, name: name, onSave: onSave),
  );

  /// The choices of [list], dragged into the order an entry is offered them.
  Widget _choices(ProjectList list) => RefreshIndicator(
    onRefresh: widget.lists.load,
    child: list.choices.isEmpty
        ? ListView(
            padding: ApiListBody.padding,
            physics: ApiListBody.physics,
            children: [Text(Words.of(context).columnsEmpty, key: ListChoicesScreen.emptyKey, textAlign: TextAlign.center)],
          )
        : ReorderableListView(
            padding: ApiListBody.padding,
            physics: ApiListBody.physics,
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) => showRefusalOf(context, widget.lists.moveChoice(list, from, to)),
            children: [for (var index = 0; index < list.choices.length; index++) _row(list, index)],
          ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.lists,
    builder: (context, _) {
      final words = Words.of(context);
      final list = widget.lists.byId(widget.listId);
      return Scaffold(
        appBar: AppBar(title: ScreenTitle(words.listsTitle, subject: list.name)),
        bottomNavigationBar: BottomButton.add(
          buttonKey: ListChoicesScreen.addKey,
          label: words.listsNewChoice,
          onPressed: widget.project.mayChangeStructure && list.id.isNotEmpty ? () => _ask(words.listsNewChoice, words.listsNewChoice, (name) => widget.lists.addChoice(list, name)) : null,
        ),
        body: ApiObjectBody(object: widget.lists, builder: (_) => _choices(list)),
      );
    },
  );
}

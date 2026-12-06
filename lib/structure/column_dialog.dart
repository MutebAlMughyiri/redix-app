// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../format/parts_line.dart';
import '../ui/change_dialog.dart';
import '../ui/drag_handle.dart';
import '../ui/messages.dart';
import '../ui/part_keys.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'project_column.dart';
import 'project_columns.dart';

/// New column, or a column's Edit, as the web's popup asks it (redix-api #196 R2, D2, D4, D6): its name, and the tables a change reaches (G2); a new one's kind, among
/// the values and the facts of the entry the project holds no column of yet (G4), which never changes once chosen; a list's choices, each held one renamed, stopped or
/// dragged into place, others added and a new one taken away; whether reports print it, always for a fixed one.
class ColumnDialog extends StatefulWidget {
  /// The dialog changing [column] of [columns], or adding one when it is [ProjectColumn.none], the tables named [tables] ticking it.
  const ColumnDialog({super.key, required this.column, required this.columns, required this.tables});

  /// The column changed; none for a new one.
  final ProjectColumn column;

  /// The project's columns.
  final ProjectColumns columns;

  /// The names of the tables ticking it.
  final List<String> tables;

  /// The column's name.
  static const nameKey = Key('column.name');

  /// The tables a change reaches.
  static const usedByKey = Key('column.usedBy');

  /// What it holds: a choice for a new one, its word for one held.
  static const holdsKey = Key('column.holds');

  /// The kind [holds] among those a new one may hold.
  static Key holdsOptionKey(ColumnHolds holds) => Key('column.holds.${holds.name}');

  /// The heading over a list's choices, saying over the held ones' ticks that they are offered.
  static const choicesKey = Key('column.choices');

  /// The choice at [at] of a list.
  static Key choiceKey(int at) => Key('column.choice.$at');

  /// The name of the choice at [at].
  static Key choiceNameKey(int at) => Key('column.choice.$at.name');

  /// Whether entries are offered the choice at [at], one held.
  static Key choiceOfferedKey(int at) => Key('column.choice.$at.offered');

  /// The handle dragging the choice at [at], one held.
  static Key choiceHandleKey(int at) => Key('column.choice.$at.handle');

  /// What takes away the new choice at [at].
  static Key choiceRemoveKey(int at) => Key('column.choice.$at.remove');

  /// What asks another choice.
  static const addChoiceKey = Key('column.choices.add');

  /// Whether reports print it.
  static const reportsKey = Key('column.reports');

  /// What a new column may hold, in the order its dialog offers them: a value of its own, or a fact of the entry (D3).
  static const kinds = [
    ColumnHolds.text,
    ColumnHolds.number,
    ColumnHolds.money,
    ColumnHolds.date,
    ColumnHolds.list,
    ColumnHolds.supplier,
    ColumnHolds.paymentMethod,
    ColumnHolds.file,
    ColumnHolds.agreement,
  ];

  @override
  State<ColumnDialog> createState() => _ColumnDialogState();
}

/// A choice of the list in the dialog: the [id] of one held, empty for a new one, its name typed, and whether entries are offered it.
class _Choice {
  _Choice(this.id, String name, {required this.isOffered}) : name = TextEditingController(text: name);

  final String id;

  final TextEditingController name;

  bool isOffered;

  TypedChoice get typed => (id: id, name: name.text, isOffered: isOffered);
}

class _ColumnDialogState extends State<ColumnDialog> {
  late final _name = TextEditingController(text: widget.column.name);
  late var _holds = widget.column.id.isEmpty ? _kinds.first : widget.column.holds;
  late var _showInReports = widget.column.showInReports;
  late final _held = [for (final choice in widget.column.choices) _Choice(choice.id, choice.name, isOffered: choice.isOffered)];
  final _added = [_Choice('', '', isOffered: true)];

  bool get _isNew => widget.column.id.isEmpty;

  /// What it may hold, one fact no column of the project holds yet (G4).
  List<ColumnHolds> get _kinds => [for (final kind in ColumnDialog.kinds) if (!widget.columns.holdsTaken(kind)) kind];

  @override
  void dispose() {
    _name.dispose();
    for (final choice in [..._held, ..._added]) {
      choice.name.dispose();
    }
    super.dispose();
  }

  Future<String> _save() => _isNew
      ? widget.columns.add(_name.text, _holds, showInReports: _showInReports, choices: [if (_holds == ColumnHolds.list) for (final choice in _added) choice.name.text])
      : widget.columns.edit(widget.column, _name.text, showInReports: _showInReports, choices: [for (final choice in [..._held, ..._added]) choice.typed]);

  /// Moves the held choice at [from] to [to], sent at once as the web's drag is.
  void _move(int from, int to) {
    setState(() => _held.insert(to, _held.removeAt(from)));
    showRefusalOf(context, widget.columns.moveChoices(widget.column, [for (final choice in _held) choice.id]));
  }

  Widget _heldChoice(int at, Words words) {
    final choice = _held[at];
    return Row(
      key: ColumnDialog.choiceKey(at),
      children: [
        DragHandle(key: ColumnDialog.choiceHandleKey(at), index: at),
        Expanded(
          child: TextField(key: ColumnDialog.choiceNameKey(at), controller: choice.name, decoration: InputDecoration(labelText: words.columnsChoiceName)),
        ),
        Checkbox(key: ColumnDialog.choiceOfferedKey(at), value: choice.isOffered, onChanged: (isOffered) => setState(() => choice.isOffered = isOffered ?? choice.isOffered)),
      ],
    );
  }

  Widget _addedChoice(int at, Words words) {
    final shown = _held.length + at;
    return Row(
      key: ColumnDialog.choiceKey(shown),
      children: [
        Expanded(
          child: TextField(key: ColumnDialog.choiceNameKey(shown), controller: _added[at].name, decoration: InputDecoration(labelText: words.columnsChoiceName)),
        ),
        IconButton(
          key: ColumnDialog.choiceRemoveKey(shown),
          tooltip: words.swipeRemove,
          icon: Icon(Icons.close, key: ColumnDialog.choiceRemoveKey(shown).icon),
          onPressed: () {
            final removed = _added[at];
            setState(() => _added.removeAt(at));
            WidgetsBinding.instance.addPostFrameCallback((_) => removed.name.dispose());
          },
        ),
      ],
    );
  }

  List<Widget> _choices(Words words) => [
    Row(
      key: ColumnDialog.choicesKey,
      children: [
        Expanded(child: Text(words.columnsChoices, key: ColumnDialog.choicesKey.title, style: Theme.of(context).textTheme.titleSmall)),
        if (_held.isNotEmpty)
          Flexible(child: Text(words.columnsOffered, key: ColumnDialog.choicesKey.label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.end)),
      ],
    ),
    if (_held.isNotEmpty)
      SizedBox(
        width: double.maxFinite,
        height: MediaQuery.sizeOf(context).height * 0.25,
        child: ReorderableListView(
          buildDefaultDragHandles: false,
          onReorderItem: _move,
          children: [for (var at = 0; at < _held.length; at++) KeyedSubtree(key: ObjectKey(_held[at]), child: _heldChoice(at, words))],
        ),
      ),
    for (var at = 0; at < _added.length; at++) _addedChoice(at, words),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: ColumnDialog.addChoiceKey,
        onPressed: () => setState(() => _added.add(_Choice('', '', isOffered: true))),
        icon: Icon(Icons.add, key: ColumnDialog.addChoiceKey.icon),
        label: Text(words.columnsNewChoice, key: ColumnDialog.addChoiceKey.label),
      ),
    ),
  ];

  Widget _kind(Words words) => _isNew
      ? DropdownButtonFormField<ColumnHolds>(
          key: ColumnDialog.holdsKey,
          initialValue: _holds,
          isExpanded: true,
          decoration: InputDecoration(labelText: words.columnsKind),
          items: [
            for (final kind in _kinds)
              DropdownMenuItem(key: ColumnDialog.holdsOptionKey(kind), value: kind, child: Text(words.text(kind.wordKey), key: ColumnDialog.holdsOptionKey(kind).label)),
          ],
          onChanged: (kind) => setState(() => _holds = kind ?? _holds),
        )
      : InputDecorator(
          decoration: InputDecoration(labelText: words.columnsKind, border: InputBorder.none),
          child: Text(words.text(_holds.wordKey), key: ColumnDialog.holdsKey),
        );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: _isNew ? words.columnsNew : words.columnsEdit,
      saveLabel: words.columnsSave,
      onSave: _save,
      children: [
        TextField(key: ColumnDialog.nameKey, controller: _name, autofocus: true, decoration: InputDecoration(labelText: words.columnsName)),
        if (widget.tables.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(words.columnsUsedBy.fill([partsLine(widget.tables)]), key: ColumnDialog.usedByKey, style: Theme.of(context).textTheme.bodySmall),
          ),
        const SizedBox(height: 12),
        _kind(words),
        if (_holds == ColumnHolds.list) ..._choices(words),
        CheckboxListTile(
          key: ColumnDialog.reportsKey,
          contentPadding: EdgeInsets.zero,
          title: Text(words.columnsInReports, key: ColumnDialog.reportsKey.title),
          value: _showInReports || _holds.isFixed,
          onChanged: _holds.isFixed ? null : (showInReports) => setState(() => _showInReports = showInReports ?? _showInReports),
        ),
      ],
    );
  }
}

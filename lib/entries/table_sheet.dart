// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../ui/arabic_spelling.dart';
import '../ui/api_list_body.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'entry_tables.dart';
import 'table_picker.dart';

/// The sheet of tables, narrowed by what is typed.
/// The sheet [TablePicker] opens: the tables an entry may go to, searched by what is typed, in a file of its own (redix-api findings row 414).
class TableSheet extends StatefulWidget {
  /// The sheet of [tables], offering those [keeps] keeps.
  const TableSheet({super.key, required this.tables, required this.keeps});

  /// The tables an entry may go to.
  final EntryTables tables;

  /// Which of them the sheet offers.
  final bool Function(EntryTable table) keeps;

  @override
  State<TableSheet> createState() => _TableSheetState();
}

class _TableSheetState extends State<TableSheet> {
  var _typed = '';

  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
  }

  /// The tables of [item] on offer that the search keeps: all of them when the item's name holds what was typed, otherwise those whose own name does, in one spelling.
  List<EntryTable> _keptOf(TableItem item) {
    bool holds(String name) => sameSpelling(name).contains(_typed);
    final offered = item.tables.where(widget.keeps).toList();
    return holds(item.name) ? offered : offered.where((table) => holds(table.name)).toList();
  }

  /// The item's general table, or its name when it takes no purchase, and under it each of its other [kept] tables.
  List<Widget> _rowsOf(TableItem item, List<EntryTable> kept) {
    final words = Words.of(context);
    final general = kept.where((table) => table.isNamedAfterItem);
    ListTile row(EntryTable table, String title, {double indent = 16}) => ListTile(
      key: TablePicker.optionKey(table.id),
      contentPadding: EdgeInsetsDirectional.only(start: indent, end: 16),
      title: Text(title, key: TablePicker.optionKey(table.id).title),
      subtitle: Text(words.text(table.kindWordKey), key: TablePicker.optionKey(table.id).subtitle),
      onTap: () => Navigator.of(context).pop(table),
    );
    return [
      if (general.isEmpty) ListTile(key: TablePicker.itemKey(item.id), title: Text(item.name, key: TablePicker.itemKey(item.id).title), enabled: false) else row(general.first, item.name),
      for (final table in kept.where((table) => !table.isNamedAfterItem)) row(table, table.name, indent: 40),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                key: TablePicker.searchKey,
                onChanged: (text) => setState(() => _typed = searchable(text)),
                decoration: InputDecoration(prefixIcon: Icon(Icons.search, key: TablePicker.searchKey.icon), hintText: words.entriesTableSearchHint),
              ),
            ),
            ListenableBuilder(
              listenable: widget.tables,
              builder: (context, _) => widget.tables.all.any((category) => category.items.any((item) => _keptOf(item).isNotEmpty)) || widget.tables.all.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(words.entriesNoTableMatch, key: TablePicker.noMatchKey),
                    ),
            ),
            Expanded(
              child: ApiListBody(
                list: widget.tables,
                emptyText: words.categoriesEmpty,
                itemBuilder: (category) {
                  final items = [for (final item in category.items) (item, _keptOf(item))].where((pair) => pair.$2.isNotEmpty).toList();
                  final title = category.name;
                  return items.isEmpty
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, key: TablePicker.categoryKey(title), style: Theme.of(context).textTheme.titleSmall),
                            for (final (item, kept) in items) ..._rowsOf(item, kept),
                          ],
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

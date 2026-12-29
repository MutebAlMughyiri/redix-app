// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'api_list_body.dart';

/// The rows an [ApiListBody] shows, each built only as it comes into view, as Flutter's builder lists build a long list (redix-api #232 R12).
class ListRows {
  /// [count] rows, the one at an index built by [row].
  const ListRows(this.count, this.row);

  /// How many rows there are.
  final int count;

  /// Builds the row at an index.
  final IndexedWidgetBuilder row;

  /// The rows in a list that scrolls, under [before] and over [after].
  Widget inList({List<Widget> before = const [], List<Widget> after = const []}) => ListView.builder(
    padding: ApiListBody.padding,
    physics: ApiListBody.physics,
    itemCount: before.length + count + after.length,
    itemBuilder: (context, index) => index < before.length
        ? before[index]
        : index < before.length + count
        ? row(context, index - before.length)
        : after[index - before.length - count],
  );
}

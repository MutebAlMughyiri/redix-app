// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import 'api_list_body.dart';

/// The rows an [ApiListBody] shows, each built only as it comes into view, as Flutter's builder lists build a long list (redix-api #232 R12), and the row under them saying
/// how the next page reads, for a list read a page at a time (redix-api #235 R5).
class ListRows {
  /// [count] rows, the one at an index built by [row], and [last] under every other.
  const ListRows(this.count, this.row, {this.last = const SizedBox.shrink()});

  /// How many rows there are.
  final int count;

  /// Builds the row at an index.
  final IndexedWidgetBuilder row;

  /// The row under the list: how its next page reads, nothing for a list read whole.
  final Widget last;

  /// The rows in a list that scrolls, under [before] and over [after], [last] under them all.
  Widget inList({List<Widget> before = const [], List<Widget> after = const []}) {
    final under = [...after, last];
    return ListView.builder(
      padding: ApiListBody.padding,
      physics: ApiListBody.physics,
      itemCount: before.length + count + under.length,
      itemBuilder: (context, index) => index < before.length
          ? before[index]
          : index < before.length + count
          ? row(context, index - before.length)
          : under[index - before.length - count],
    );
  }
}

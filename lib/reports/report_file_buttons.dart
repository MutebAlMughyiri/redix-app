// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import '../ui/act_once.dart';
import 'report_files.dart';

/// The buttons that get a report's files: the PDF, the workbook, printing, and any [kinds] given; gray, never hidden, for whoever may not take them (redix-api #131).
class ReportFileButtons extends StatelessWidget {
  /// The buttons of the report at [address], named [name], through [files], working while [mayTake].
  const ReportFileButtons({super.key, required this.files, required this.address, required this.name, required this.mayTake, this.kinds = const [ReportFileKind.pdf, ReportFileKind.excel, ReportFileKind.print]});

  /// The button of [kind] for the report [name].
  static Key buttonKey(String name, ReportFileKind kind) => Key('reportFile.$name.${kind.name}');

  /// The choice of [handing] for that file, once its button asks.
  static Key handingKey(String name, ReportFileKind kind, FileHandling handing) => Key('reportFile.$name.${kind.name}.${handing.name}');

  /// The way to the files.
  final ReportFiles files;

  /// The report's address, before the file's own end.
  final String address;

  /// The files' name.
  final String name;

  /// Which buttons show.
  final List<ReportFileKind> kinds;

  /// Whether the signed-in user may take the files, holding «يُصدر التقارير» (redix-api #131).
  final bool mayTake;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final kind in kinds)
          ActOnce(builder: (once) => OutlinedButton.icon(
            key: buttonKey(name, kind),
            icon: Icon(kind.icon, key: buttonKey(name, kind).icon),
            label: Text(words.text(kind.wordKey), key: buttonKey(name, kind).label),
            onPressed: once(mayTake ? () => handReportFile(context, files, address, name, kind) : null),
          )),
      ],
    );
  }
}

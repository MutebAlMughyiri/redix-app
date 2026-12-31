// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import '../ui/act_once.dart';
import 'report_files.dart';
import 'report_file_kind.dart';
import 'file_handling.dart';

/// The buttons that get a report's files: the PDF, the workbook, printing, and any [kinds] given; gray, never hidden, for whoever may not take them (redix-api #131).
class ReportFileButtons extends StatelessWidget {
  /// The buttons of the report at [address], named [name], through [files], gray while [reason] says why the user may not take them.
  const ReportFileButtons({super.key, required this.files, required this.address, required this.name, required this.reason, this.kinds = const [ReportFileKind.pdf, ReportFileKind.excel, ReportFileKind.print]});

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

  /// Why the signed-in user may not take the files, without «تنزيل التقارير» (redix-api #131, #208 R1); empty while they may.
  final String reason;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final kind in kinds)
          Tooltip(
            message: reason,
            child: ActOnce(builder: (once) => OutlinedButton.icon(
              key: buttonKey(name, kind),
              icon: Icon(kind.icon, key: buttonKey(name, kind).icon),
              label: Text(words.text(kind.wordKey), key: buttonKey(name, kind).label),
              onPressed: once(reason.isEmpty ? () => handReportFile(context, files, address, name, kind) : null),
            )),
          ),
      ],
    );
  }
}

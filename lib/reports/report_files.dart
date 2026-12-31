// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../attachments/phone_files.dart';
import '../auth/session.dart';
import '../auth/server_clock.dart';
import '../ui/busy.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'report_file_buttons.dart';
import 'file_handling.dart';
import 'report_file_kind.dart';

/// Gets a report's or a document's file from the API and saves, shares or prints it on the phone (UC-059, redix-api #102): the one way any screen does so.
class ReportFiles {
  /// The files read through [_session], handed to the phone through [_capture].
  ReportFiles(this._session, this._capture);

  final Session _session;

  /// The server's clock, as the session these are read through knows it (redix-app #107).
  ServerClock get clock => _session.requests.clock;
  final PhoneFiles _capture;

  /// Gets the file at [address] of [kind], named [name], and does [handing] with it. Returns the word key of what to tell the person: why it could not, or that it was saved; empty when there is nothing to say.
  Future<String> hand(String address, String name, ReportFileKind kind, FileHandling handing) =>
      handFile(address.contains('?') ? address.replaceFirst('?', '/${kind.extension}?') : '$address/${kind.extension}', '$name.${kind.extension}', kind.mimeType, handing);

  /// Gets the file at [path], named [name] and holding [mimeType], and does [handing] with it; answers as [hand] does.
  Future<String> handFile(String path, String name, String mimeType, FileHandling handing) async {
    try {
      final response = await _session.requests.read(path, file: true);
      if (response.statusCode != 200) {
        return WordKey.reportsFileFailed;
      }
      return await handing.handTo(_capture, response.bodyBytes, name, mimeType);
    } on Exception catch (error) {
      debugPrint('$path not handed: $error');
      return WordKey.reportsFileFailed;
    }
  }
}

/// Gets the report file of [kind] at [address], named [name], through [files], and hands it on: at once when the kind is handed one way, as printing is, otherwise after
/// asking whether to save or share it. The one way a button or a menu choice gets a report's file (the owner, 12 Nov 2026: a contract's ⋮ holds its PDF and Excel).
Future<void> handReportFile(BuildContext context, ReportFiles files, String address, String name, ReportFileKind kind) async {
  Future<void> run(FileHandling handing) => showRefusalOf(context, whileBusy(context, files.hand(address, name, kind, handing)));
  if (kind.handings.length == 1) {
    return run(kind.handings.single);
  }
  final words = Words.of(context);
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final handing in kind.handings)
            ListTile(
              key: ReportFileButtons.handingKey(name, kind, handing),
              title: Text(words.text(handing.wordKey), key: ReportFileButtons.handingKey(name, kind, handing).title),
              onTap: () {
                Navigator.pop(sheet);
                run(handing);
              },
            ),
        ],
      ),
    ),
  );
}

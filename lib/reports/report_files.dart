// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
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

Future<String> _save(PhoneFiles capture, Uint8List bytes, String name, String mimeType) async {
  await capture.saveFile(bytes, name, mimeType);
  return WordKey.reportsDownloaded;
}

Future<String> _share(PhoneFiles capture, Uint8List bytes, String name, String mimeType) async {
  await capture.shareFile(bytes, name, mimeType);
  return '';
}

Future<String> _print(PhoneFiles capture, Uint8List bytes, String name, String mimeType) async {
  await capture.printPdf(bytes, name);
  return '';
}

/// What can be done with a report's file on the phone (FR-48).
enum FileHandling {
  /// Kept in the phone's Download folder, to be copied to a computer.
  save(WordKey.reportsSave, _save),

  /// Handed to the share sheet, for WhatsApp or email.
  share(WordKey.reportsShare, _share),

  /// Sent to the phone's printer, with a preview.
  print(WordKey.reportsPrint, _print);

  const FileHandling(this.wordKey, this.handTo);

  /// The key of the word that names it.
  final String wordKey;

  /// Does it with bytes of a mime type, named as given, through a capture. Returns the word key of what to tell the person; empty when there is nothing to say.
  final Future<String> Function(PhoneFiles capture, Uint8List bytes, String name, String mimeType) handTo;
}

/// A kind of file a report comes as, and what can be done with it.
enum ReportFileKind {
  /// The PDF.
  pdf('pdf', 'application/pdf', WordKey.reportsPdf, Icons.picture_as_pdf_outlined, [FileHandling.save, FileHandling.share]),

  /// The workbook.
  excel('xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', WordKey.reportsExcel, Icons.table_chart_outlined, [FileHandling.save, FileHandling.share]),

  /// The PDF, printed.
  print('pdf', 'application/pdf', WordKey.reportsPrint, Icons.print_outlined, [FileHandling.print]),

  /// A project's tables, as a project workbook (UC-071, redix-api #199).
  tables('xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', WordKey.projectsExportTables, Icons.table_rows_outlined, [FileHandling.save, FileHandling.share]),

  /// A project's archive (UC-073).
  archive('json', 'application/json', WordKey.projectsArchive, Icons.archive_outlined, [FileHandling.save, FileHandling.share]),

  /// Every file of the VAT statement's expenses, as one ZIP (the owner, 28 Dec 2026, redix-app #113).
  vatFiles('zip', 'application/zip', WordKey.vatFiles, Icons.folder_zip_outlined, [FileHandling.save, FileHandling.share]);

  const ReportFileKind(this.extension, this.mimeType, this.wordKey, this.icon, this.handings);

  /// The end of the file's address and of its name.
  final String extension;

  /// What the file is.
  final String mimeType;

  /// The key of the word on its button.
  final String wordKey;

  /// Its button's icon.
  final IconData icon;

  /// What its button offers; asked once when there is more than one.
  final List<FileHandling> handings;
}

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

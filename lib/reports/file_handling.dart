// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import '../attachments/phone_files.dart';
import '../words/word_getters.g.dart';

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

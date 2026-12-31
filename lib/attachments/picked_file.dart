// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import '../words/word_getters.g.dart';
import 'file_kind.dart';

/// What the camera or the files gave: a file, nothing when the person went back, or why neither.
class PickedFile {
  /// The file named [name] at [path], holding [bytes], of the kind its name says.
  PickedFile(this.name, this.path, this.bytes) : failure = '', kind = FileKind.ofName(name);

  /// A file as the API kept it, named [name] and holding [bytes], of the kind its [contentType] says whatever its name: a PDF kept without .pdf in its name is still a
  /// PDF (redix-api findings row 408).
  PickedFile.kept(this.name, this.bytes, String contentType) : path = '', failure = '', kind = FileKind.of(contentType);

  /// Nothing, for a person who went back without choosing.
  PickedFile.none() : name = '', path = '', bytes = Uint8List(0), failure = '', kind = FileKind.other;

  /// Nothing, because of the word key [failure].
  PickedFile.failed(this.failure) : name = '', path = '', bytes = Uint8List(0), kind = FileKind.other;

  /// The file named [name] at [path] as it was read, holding [bytes]: one that holds nothing says it is empty, rather than counting as nothing picked (findings row 193).
  factory PickedFile.read(String name, String path, Uint8List bytes) => bytes.isEmpty ? PickedFile.failed(WordKey.attachmentsFileEmpty) : PickedFile(name, path, bytes);

  /// The file's name.
  final String name;

  /// Where it is on the phone.
  final String path;

  /// What it holds, already compressed if it is a picture.
  final Uint8List bytes;

  /// The word key of why there is no file; empty otherwise.
  final String failure;

  /// What it is: a picture, a PDF or another file.
  final FileKind kind;

  /// True when there is no file.
  bool get isNone => bytes.isEmpty;

  /// True for a PDF, which shows no picture.
  bool get isPdf => kind == FileKind.pdf;
}

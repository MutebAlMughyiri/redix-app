// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io' show gzip;

import 'package:http/http.dart' as http;

/// The client every request of the app goes through, its body gzipped when it is over 1 KB and not a file compressed already - a PDF, a
/// workbook, a ZIP or a picture - by the one rule the server and the web page follow both ways (the owner, 30 Dec 2026, redix-api #232): a
/// project file of 10,000 rows goes from 1.6 MB to a few KB, which a slow link pays twice, for the preview and for the import.
class GzippedClient extends http.BaseClient {
  /// The client that gzips each body before [_sending] sends it.
  GzippedClient(this._sending);

  /// The client that sends each request once it is ready: the default one, or Netoscope's in a build that keeps its calls.
  final http.Client _sending;

  /// The largest body sent as it is: on 1 KB or less gzip gains less than its own header and work.
  static const _least = 1024;

  /// The endings of the files compressed already, which go as they are whatever their size, as the server's own list leaves them.
  static const _compressedAlready = ['.pdf', '.xlsx', '.docx', '.pptx', '.zip', '.jpg', '.jpeg', '.png', '.webp', '.gif'];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.MultipartRequest && request.files.any((file) => _compressedAlready.any((file.filename ?? '').toLowerCase().endsWith))) {
      return _sending.send(request);
    }
    final body = await request.finalize().toBytes();
    final zipped = body.length > _least;
    final sent = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = zipped ? gzip.encode(body) : body;
    if (zipped) {
      sent.headers['Content-Encoding'] = 'gzip';
    }
    return _sending.send(sent);
  }

  @override
  void close() => _sending.close();
}

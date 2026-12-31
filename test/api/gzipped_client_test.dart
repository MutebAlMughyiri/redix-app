// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:redix/api/gzipped_client.dart';

/// Sends [request] through a [GzippedClient] whose sending end keeps what arrived, and answers what arrived.
Future<http.Request> arrivedOf(http.BaseRequest request) async {
  final arrived = <http.Request>[];
  await GzippedClient(MockClient((sent) async {
    arrived.add(sent);
    return http.Response('{}', 200);
  })).send(request);
  return arrived.single;
}

void main() {
  test('redix-api #232: a body over 1 KB is sent gzipped, said so, and unzips to the same body', () async {
    final body = jsonEncode({'rows': List.filled(200, 'row')});
    final arrived = await arrivedOf(http.Request('POST', Uri.parse('https://api.test/projects'))..headers['Content-Type'] = 'application/json'..body = body);
    expect(arrived.headers['Content-Encoding'], 'gzip');
    expect(arrived.headers['Content-Type'], startsWith('application/json'));
    expect(utf8.decode(gzip.decode(arrived.bodyBytes)), body);
  });

  test('redix-api #232: a body of 1 KB or less is sent as it is', () async {
    final arrived = await arrivedOf(http.Request('POST', Uri.parse('https://api.test/projects'))..body = jsonEncode({'name': 'Project A'}));
    expect(arrived.headers.containsKey('Content-Encoding'), isFalse);
    expect(utf8.decode(arrived.bodyBytes), jsonEncode({'name': 'Project A'}));
  });

  test('redix-api #232: a project file over 1 KB is sent gzipped as its form', () async {
    final file = utf8.encode(jsonEncode({'format': 'redix.project', 'rows': List.filled(200, 'row')}));
    final arrived = await arrivedOf(http.MultipartRequest('POST', Uri.parse('https://api.test/projects/p/project-file'))
      ..files.add(http.MultipartFile.fromBytes('file', file, filename: 'project.json')));
    expect(arrived.headers['Content-Encoding'], 'gzip');
    expect(arrived.headers['content-type'] ?? arrived.headers['Content-Type'], startsWith('multipart/form-data; boundary='));
    expect(utf8.decode(gzip.decode(arrived.bodyBytes)), contains('"format":"redix.project"'));
  });

  test('redix-api #232: a PDF goes as it is whatever its size, being compressed already', () async {
    final arrived = await arrivedOf(http.MultipartRequest('POST', Uri.parse('https://api.test/attachments'))
      ..files.add(http.MultipartFile.fromBytes('file', List.filled(4096, 37), filename: 'Invoice.PDF')));
    expect(arrived.headers.containsKey('Content-Encoding'), isFalse);
    expect(arrived.bodyBytes.length, greaterThan(4096));
  });
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/config/limit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => config.apply({}));

  test('UC-070: the values the API answers are taken, and kept for the next start', () async {
    SharedPreferences.setMockInitialValues({});
    final api = MockClient((request) async => http.Response(jsonEncode({'requestTimeoutSeconds': '10', 'fileTimeoutSeconds': '120'}), 200));
    final read = AppConfig();

    await http.runWithClient(read.refresh, () => api);
    final next = AppConfig();
    await next.restore();

    expect((read.requestTimeout, read.fileTimeout), (const Duration(seconds: 10), const Duration(seconds: 120)));
    expect((next.requestTimeout, next.fileTimeout), (const Duration(seconds: 10), const Duration(seconds: 120)));
  });

  test("redix-api #97 D2: the largest picture is the API's pictureLimitBytes, zero until it is first read", () {
    final read = AppConfig();
    expect(read.pictureLimitBytes, 0);

    read.apply({'pictureLimitBytes': '500000'});

    expect(read.pictureLimitBytes, 500000);
  });

  test("redix-api #107 R8: a text is too long past the API's limit, read under the limit's key and counted in characters once trimmed; never before it is read", () {
    final read = AppConfig();
    expect(read.isTooLong('أ' * 5000, Limit.entryDescription), isFalse);

    read.apply({'entryDescriptionMaxLength': '4', 'nameMaxLength': '3', 'transferNotesMaxLength': '5'});

    expect(read.isTooLong('  دفعة  ', Limit.entryDescription), isFalse);
    expect(read.isTooLong('دفعات', Limit.entryDescription), isTrue);
    expect(read.isTooLong('دفعة', Limit.name), isTrue);
    expect(read.isTooLong('دفعات', Limit.transferNotes), isFalse);
  });

  test('UC-070: without a network the kept values stay', () async {
    SharedPreferences.setMockInitialValues({'config': jsonEncode({'requestTimeoutSeconds': '15', 'fileTimeoutSeconds': '90'})});
    final kept = AppConfig();
    await kept.restore();

    await http.runWithClient(kept.refresh, () => MockClient((request) async => throw const SocketExceptionLike()));

    expect(kept.requestTimeout, const Duration(seconds: 15));
  });

  testWidgets('UC-070: a request with no answer is given up after its time, a file after its own', (tester) async {
    config.apply({'requestTimeoutSeconds': '10', 'fileTimeoutSeconds': '120'});
    var request = false;
    var file = false;
    unawaited(timed(Completer<void>().future).catchError((Object _) => request = true));
    unawaited(timed(Completer<void>().future, file: true).catchError((Object _) => file = true));

    await tester.pump(const Duration(seconds: 9));
    expect((request, file), (false, false));
    await tester.pump(const Duration(seconds: 2));
    expect((request, file), (true, false));
    await tester.pump(const Duration(seconds: 110));
    expect(file, isTrue);
  });

  testWidgets('UC-070: before the config was ever read a request waits as long as the phone lets it', (tester) async {
    var gaveUp = false;
    unawaited(timed(Completer<void>().future).catchError((Object _) => gaveUp = true));

    await tester.pump(const Duration(minutes: 10));

    expect(gaveUp, isFalse);
  });
}

/// A network failure as the phone reports one.
class SocketExceptionLike implements Exception {
  const SocketExceptionLike();
}

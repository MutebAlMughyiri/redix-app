// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:http/http.dart' as http;

import '../words/word_getters.g.dart';

/// The API's address, from the environment's config file: `--dart-define-from-file=config/dev.json` for automated runs, `config/qa.json` for
/// The owner's own testing, `config/prod.json` for a release (redix-api #118). Empty when the app was built without one.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// The host a shared entry's link names (redix-app #83), from the environment's config file like [apiBaseUrl]: the go-live domain in `config/prod.json`; `redix.test`
/// until then, which Android hands to REDIX without looking it up. The Android manifest is given the same value by the build.
const linkHost = String.fromEnvironment('LINK_HOST', defaultValue: 'redix.test');

/// This build's own link scheme, its application id: `com.techdetails.redix`, then the build's APP_ID_SUFFIX, as the Android build names it. REDIX's page after
/// Google sends the phone back to it, so the build that began a sign-in finishes it (redix-api #188 D5).
const appLinkScheme = 'com.techdetails.redix${String.fromEnvironment('APP_ID_SUFFIX')}';

/// The address of an API [path], such as `/auth/refresh`.
Uri apiUri(String path) => Uri.parse('$apiBaseUrl$path');

/// The client every call to the API goes through: the one `main` runs the app with (package:http's runWithClient), or a test's own. It is never
/// closed, so its connection stays open between calls and each pays one round trip rather than the three a new connection costs, as package:http's
/// top-level calls open and close one per request (redix-api findings row 557).
http.Client get apiClient => http.Client();

/// The headers of a request that sends JSON.
const jsonHeaders = {'Content-Type': 'application/json'};

/// The JSON [response] carries, read as UTF-8 so Arabic arrives unbroken.
dynamic jsonOf(http.Response response) => jsonDecode(utf8.decode(response.bodyBytes));

/// What [response] carries, made by [make]: the one way an answer becomes what the app holds. An answer in a shape this version does not read, as a copy an earlier
/// version kept on the phone may be, throws a [FormatException] as an answer that is not JSON does, so every reader treats it as nothing kept and the next read comes
/// from the API (redix-api #126); no reader keeps a way to read an old shape. A field of another type is a [TypeError], a name this version's enum does not hold an
/// [ArgumentError].
T madeFrom<T>(http.Response response, T Function(Object? json) make) {
  try {
    return make(jsonOf(response));
  } on TypeError catch (error) {
    throw FormatException('An answer in a shape this version does not read: $error');
  } on ArgumentError catch (error) {
    throw FormatException('An answer in a shape this version does not read: $error');
  }
}

/// When the API answered [response], by its own clock, as its Date header says, a kept copy's when it was read; the phone's clock for an answer that says none.
DateTime answeredAtOf(http.Response response) => HttpDate.parse(response.headers['date'] ?? HttpDate.format(DateTime.now()));

/// The JSON object [response] carries; empty when its body is empty or holds something else.
Map<String, dynamic> answerOf(http.Response response) {
  final answer = response.body.isEmpty ? null : jsonOf(response);
  return answer is Map<String, dynamic> ? answer : const {};
}

/// An answer's fields, each read as the empty value of its type when the API left it out, since it writes no field for an empty value: the one place
/// absence is decided (redix-api #156 D5), so every reader is unconditional.
extension AnswerFields on Map<String, dynamic> {
  /// The text under [key]; empty when the answer has none.
  String text(String key) => this[key] as String? ?? '';

  /// The whole number under [key]; 0 when the answer has none.
  int count(String key) => this[key] as int? ?? 0;

  /// The yes or no under [key]; false when the answer has none.
  bool flag(String key) => this[key] as bool? ?? false;

  /// The list under [key]; empty when the answer has none.
  List<dynamic> list(String key) => this[key] as List<dynamic>? ?? const [];
}

/// The codes a bare status carries (redix-api #150 R7): they name what went wrong for the logs and the trace, not a reason a person can act on.
const statusCodes = {'badRequest', 'signInRequired', 'forbidden', 'notFound', 'unsupportedMediaType', 'tooManyRequests', 'unexpected', 'unavailable', 'failed'};

/// The word key, under [prefix], of the refusal [answer] names, as [refusalKeyOf] says it; `prefix.refused` when it names no code.
String refusalOf(Map<String, dynamic> answer, String prefix) => refusalKeyOf(answer['code'] as String? ?? 'refused', prefix);

/// The word key, under [prefix], of the refusal [response] answers, as [refusalOf] says it; empty once the API took what was sent.
String refusalIn(http.Response response, String prefix) => response.statusCode < 300 ? '' : refusalOf(answerOf(response), prefix);

/// The word key, under [prefix], of the refusal [code]: a finished project's one sentence whatever area refused (redix-api findings row 529),
/// `prefix.refused` for a bare status's code, which names no reason of its own, otherwise `prefix.code`.
String refusalKeyOf(String code, String prefix) {
  if (code == 'projectFinished') return WordKey.projectsProjectFinished;
  return '$prefix.${statusCodes.contains(code) ? 'refused' : code}';
}

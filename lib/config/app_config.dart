// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appBuildNumber;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../auth/permission.dart';

/// A limit the API's checks hold to, which `GET /config` answers under its [key] (redix-api #107 R8).
enum Limit {
  /// The longest description an entry keeps (BR-11).
  entryDescription('entryDescriptionMaxLength'),

  /// The longest name anything of a project may have: an account, an item, a table (naming.MaxLength).
  name('nameMaxLength'),

  /// The longest notes a transfer keeps (FR-23).
  transferNotes('transferNotesMaxLength'),

  /// The longest name a person may have (UC-007).
  personName('personNameMaxLength'),

  /// The longest mobile (UC-007).
  mobile('mobileMaxLength'),

  /// The longest email (redix-api #127).
  email('emailMaxLength'),

  /// The longest role name a person has in a project (the owner, 9 Nov 2026).
  roleName('roleNameMaxLength'),

  /// The longest reason a permission request or its refusal gives (redix-api #112 R8).
  permissionReason('permissionReasonMaxLength'),

  /// The longest description a project keeps (UC-004).
  projectDescription('projectDescriptionMaxLength'),

  /// The longest reason a project's rejection gives (AC-52.2).
  projectReason('projectReasonMaxLength'),

  /// The longest map link a project keeps as its location (redix-api #194).
  projectLocation('projectLocationMaxLength'),

  /// The longest reason an entry's rejection gives (AC-19.1).
  approvalReason('approvalReasonMaxLength'),

  /// The longest notes a contract keeps (UC-020).
  contractNotes('contractNotesMaxLength'),

  /// The most digits a supplier's VAT number has (BR-16).
  vatNumber('vatNumberMaxLength'),

  /// The longest name a document keeps (UC-064).
  documentName('documentNameMaxLength'),

  /// The longest group a document is kept in (UC-064).
  documentGroup('documentGroupMaxLength'),

  /// The longest value an entry gives a text column (FR-41).
  columnValue('columnValueMaxLength');

  const Limit(this.key);

  /// The key `GET /config` answers it under.
  final String key;
}

/// The configurable values the API keeps (UC-070): how long a request waits for its answer, and how large a picture may be (redix-api #97 D2); and the fixed limits
/// its checks hold to, so a field is checked against the API's own number before it is sent (redix-api #107 R8). Read at start, before anyone signs in, and kept for
/// the next start. Until the first answer ever arrives each is zero: a request waits as long as the phone lets it, and a picture or a description is sent as it is,
/// for the API to refuse. It tells its listeners when the values arrive: the sign-in screen shows Google's button as the instance's answer says (redix-api #188 R7).
class AppConfig extends ChangeNotifier {
  static const _keptKey = 'config';

  var _requestTimeout = Duration.zero;
  var _fileTimeout = Duration.zero;
  var _pictureLimitBytes = 0;
  var _fileLimitBytes = 0;
  var _limits = const <Limit, int>{};
  var _codeDigits = 0;
  var _codeLifetime = Duration.zero;
  var _pageSize = 0;
  var _pageMost = 0;
  var _googleSignIn = 0;
  var _telegramSignIn = 0;
  var _updateLink = '';
  var _everyMember = const <Permission>[];
  var _quickRejectionReasons = const <String>[];
  final _mustUpdate = ValueNotifier(false);

  /// How long any request waits for its answer before the app says there is no connection.
  Duration get requestTimeout => _requestTimeout;

  /// How long a file sent or read waits: an invoice, a document, a report's file.
  Duration get fileTimeout => _fileTimeout;

  /// The size a picture an entry keeps must stay under, in bytes, the API's pictureLimitBytes (NFR-06, redix-api #97 D2); zero until it is first read.
  int get pictureLimitBytes => _pictureLimitBytes;

  /// Whether [text] is longer than [limit] lets it be (redix-api #107 R8), counted as the API counts it: in characters, once trimmed. Never before the limit
  /// is first read.
  bool isTooLong(String text, Limit limit) => _most(limit) > 0 && text.trim().runes.length > _most(limit);

  /// The most characters a field may hold under [limit], for its maxLength: the API's number, or -1, TextField.noMaxLength, which counts with no limit, before the
  /// limit is first read (redix-api #107 R8).
  int fieldLengthOf(Limit limit) => _most(limit) > 0 ? _most(limit) : -1;

  int _most(Limit limit) => _limits[limit] ?? 0;

  /// Whether a file of [bytes] is larger than a document's may be, the API's fileLimitBytes (NFR-06, redix-api #97 D2, #107 R2). Never before it is first read.
  bool isTooLargeAFile(int bytes) => _fileLimitBytes > 0 && bytes > _fileLimitBytes;

  /// How many rows a page of a history holds, the API's pageSize (redix-api #97 row 6, #212 R7); zero until it is first read, when no page counts as full.
  int get pageSize => _pageSize;

  /// The most entries one read may ask, the API's pageMost (redix-api #212 R6, R8); zero until it is first read, when a read asks as many as it shows.
  int get pageMost => _pageMost;

  /// Whether the API's instance offers signing in with Google, its googleSignIn (redix-api #188 R7): the sign-in screen shows Google's button only then.
  bool get offersGoogleSignIn => _googleSignIn == 1;

  /// Whether the API's instance sends a mobile's code by Telegram, its telegramSignIn (redix-api #215 R3).
  bool get offersTelegramSignIn => _telegramSignIn == 1;

  /// This build's number, which every test build carries as its GitHub run number (redix-app #129 D1); 0 for a build that names none.
  static final thisBuild = int.tryParse(appBuildNumber ?? '') ?? 0;

  /// Whether this build is below the lowest the API serves, its appMinimumBuild, so the update screen alone opens (redix-app #129 R1, R7); never while
  /// the minimum is 0.
  bool get mustUpdate => _mustUpdate.value;

  /// Whether [mustUpdate] holds, for the router to follow. Like the session's access, it tells its listeners only when that changes: a router refresh on each
  /// config read gave every pushed screen a new route future (flutter/flutter#128122), so the home did not read again on coming back (findings row 516).
  Listenable get mustUpdateTurns => _mustUpdate;

  /// Where the update screen's Update button sends the phone, the API's appUpdateLink (redix-app #129 R4); empty until the instance names one.
  String get updateLink => _updateLink;

  /// The permissions every member holds, which the form adding a person ticks, the API's everyMember (redix-api #208 R5, findings row 645); none until it
  /// is first read.
  List<Permission> get everyMember => _everyMember;

  /// The keys of the words a rejection offers to pick rather than type, the API's quickRejectionReasons (findings row 646); none until it is first read.
  List<String> get quickRejectionReasons => _quickRejectionReasons;

  /// Whether [code] has the shape of the codes the API's emails carry: exactly its codeDigits Western digits (redix-api #190 R18, #107 R8). Any code has it before
  /// the config was first read.
  bool isCodeShaped(String code) => _codeDigits == 0 || RegExp('^[0-9]{$_codeDigits}\$').hasMatch(code);

  /// How long a code may be typed, the API's codeLifetimeMinutes (redix-api #190 R6): the app reopens at the code screen only within it (redix-api findings row
  /// 445). Zero until it is first read, when it never does.
  Duration get codeLifetime => _codeLifetime;

  /// Takes the values kept from the last start, none on a first start.
  Future<void> restore() async {
    final kept = (await SharedPreferences.getInstance()).getString(_keptKey) ?? '{}';
    apply(jsonDecode(kept) as Map<String, dynamic>);
  }

  /// Reads the values from the API and keeps them for the next start; without a network the kept ones stay.
  Future<void> refresh() async {
    try {
      final response = await timed(apiClient.get(apiUri('/config')));
      if (response.statusCode == 200) {
        apply(jsonOf(response) as Map<String, dynamic>);
        await (await SharedPreferences.getInstance()).setString(_keptKey, utf8.decode(response.bodyBytes));
      }
    } on Exception catch (error) {
      debugPrint('Config not read: $error');
    }
  }

  /// Reads the values again when no code lifetime is held, as after a first start with no network: a code asked for then would show as
  /// expired at once, and Sign in stay gray until the app restarts (redix-api findings row 507).
  Future<void> holdCodeLifetime() async {
    if (_codeLifetime == Duration.zero) {
      await refresh();
    }
  }

  /// Takes [values] as the API answers them, each by its key as text.
  @visibleForTesting
  void apply(Map<String, dynamic> values) {
    _requestTimeout = Duration(seconds: _wholeOf(values, 'requestTimeoutSeconds'));
    _fileTimeout = Duration(seconds: _wholeOf(values, 'fileTimeoutSeconds'));
    _pictureLimitBytes = _wholeOf(values, 'pictureLimitBytes');
    _fileLimitBytes = _wholeOf(values, 'fileLimitBytes');
    _limits = {for (final limit in Limit.values) limit: _wholeOf(values, limit.key)};
    _codeDigits = _wholeOf(values, 'codeDigits');
    _codeLifetime = Duration(minutes: _wholeOf(values, 'codeLifetimeMinutes'));
    _pageSize = _wholeOf(values, 'pageSize');
    _pageMost = _wholeOf(values, 'pageMost');
    _googleSignIn = _wholeOf(values, 'googleSignIn');
    _telegramSignIn = _wholeOf(values, 'telegramSignIn');
    _mustUpdate.value = thisBuild < _wholeOf(values, 'appMinimumBuild');
    _updateLink = values.text('appUpdateLink');
    _everyMember = Permission.named(_listOf(values, 'everyMember'));
    _quickRejectionReasons = _listOf(values, 'quickRejectionReasons');
    notifyListeners();
  }

  /// The whole number [values] holds under [key]; zero for none.
  static int _wholeOf(Map<String, dynamic> values, String key) => int.tryParse(values.text(key)) ?? 0;

  /// The list [values] holds under [key], its members joined by commas; none for none.
  static List<String> _listOf(Map<String, dynamic> values, String key) => [for (final member in values.text(key).split(',')) if (member.isNotEmpty) member];
}

/// The app's one config, read at start.
final config = AppConfig();

/// The answer to [request], given up after the configured time (UC-070): a [file] sent or read waits [AppConfig.fileTimeout], any other request
/// [AppConfig.requestTimeout]. Giving up throws a [TimeoutException], an [Exception] every caller already answers as no connection.
Future<T> timed<T>(Future<T> request, {bool file = false}) {
  final limit = file ? config.fileTimeout : config.requestTimeout;
  return limit == Duration.zero ? request : request.timeout(limit);
}

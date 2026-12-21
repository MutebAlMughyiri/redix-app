// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:http/http.dart' as http;

/// What a case on the phone cannot do for itself, asked of `tool/patrol_pc_helper.ps1` on the PC.
class Pc {
  Pc._();

  /// Cuts the phone's link to the API. It travels by USB through `adb reverse`, so airplane mode would not cut it.
  static Future<void> cutNetwork() => _ask('network/off');

  /// Puts the phone's link to the API back.
  static Future<void> restoreNetwork() => _ask('network/on');

  /// Opens [link] as a tap on it in another app would.
  static Future<void> openLink(String link) => _ask('link?${Uri.encodeComponent(link)}');

  /// Opens [link] as a tap on the «إضافة قيد» home-screen widget does: straight to the app, its button's link or a row's (redix-app #86).
  static Future<void> tapTheWidget(String link) => _ask('widget?${Uri.encodeComponent(link)}');

  /// Copies the file named [name] from the app's own folder on the phone to its Download folder, where the phone's file picker lists it.
  static Future<void> copyToDownloads(String name) => _ask('to-downloads?${Uri.encodeComponent(name)}');

  /// Shares the phone's file at [path], of the type [mimeType], into the app, as another app's share sheet does.
  static Future<void> shareIntoTheApp(String path, String mimeType) => _ask('share-in?${Uri.encodeComponent('$mimeType|$path')}');

  /// Turns the phone's own dark mode on, as its settings would.
  static Future<void> turnPhoneDark() => _ask('phone/dark');

  /// Turns the phone's own dark mode off.
  static Future<void> turnPhoneLight() => _ask('phone/light');

  /// Puts the phone's own dark mode back as it was before a case changed it, whichever its owner chose.
  static Future<void> restorePhone() => _ask('phone/restore');

  /// Closes Notepad with nothing saved, so a case leaves no note on the phone.
  static Future<void> closeNotepad() => _ask('notepad/close');

  /// Closes the other app a case opened over this one, once it is in front, so it cannot come back over a later case.
  static Future<void> closeTheAppInFront() => _ask('front/close');

  /// Whether the phone has HUAWEI's Notepad, to send a shared text to: the CI emulator has none (findings row 268).
  static Future<bool> hasNotepad() async => await _status('notepad/installed') == 200;

  /// Throws unless a file whose name starts with [start] reached the phone's Download folder in the last two minutes, and removes what it found so the case leaves nothing behind.
  static Future<void> expectDownloaded(String start) => _ask('downloaded?${Uri.encodeComponent(start)}');

  /// The code the API last mailed to [email], read where this PC's API keeps its emails and taken from there, so no later case reads it again (redix-api #190). The mail
  /// leaves after the answer, so it is waited for.
  static Future<String> codeFor(String email) async {
    for (var tries = 0; tries < 60; tries++) {
      final answer = await _answer('code?${Uri.encodeComponent(email)}');
      if (answer.statusCode == 200) {
        return answer.body;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw StateError('No code was mailed to $email');
  }

  /// Keeps [value] as the API's setting [key], as an instance's settings file does through setup.sh (redix-app #129); the API answers it at the next /config.
  static Future<void> keepSetting(String key, String value) => _ask('setting?${Uri.encodeComponent('$key=$value')}');

  /// Starts counting the API calls made from here on, as the PC's dev API logs them (redix-app #122 D13).
  static Future<void> markCalls() => _ask('calls/mark');

  /// The calls the user [userId] made since [markCalls], each "METHOD route" as the API logs it, in the order it answered them. The API logs a call once it has answered, so the
  /// case's last call is waited for.
  static Future<List<String>> callsOf(String userId) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    final answer = await _answer('calls?${Uri.encodeComponent(userId)}');
    if (answer.statusCode != 200) {
      throw StateError('The PC answered ${answer.statusCode} to calls');
    }
    return const LineSplitter().convert(answer.body);
  }

  /// Keeps a case's [record] in the run's folder on the PC, with a picture of the phone's screen as it ended, which the PC takes (redix-api #216). The record goes as
  /// base64, so the PC reads it whole, Arabic and all.
  static Future<void> keepCase(Map<String, Object> record) async {
    final answer = await http.post(Uri.parse('http://127.0.0.1:5011/case'), body: base64Encode(utf8.encode(jsonEncode(record))));
    if (answer.statusCode != 200) {
      throw StateError('The PC answered ${answer.statusCode} to case');
    }
  }

  /// Keeps one line about a case in a file on the PC: whether it passed, how long it took, and why it failed.
  static Future<void> note(String line) => _ask('note?${Uri.encodeComponent(line.length > 1500 ? line.substring(0, 1500) : line)}');

  static Future<void> _ask(String what) async {
    final status = await _status(what);
    if (status != 200) {
      throw StateError('The PC answered $status to $what');
    }
  }

  static Future<int> _status(String what) async => (await _answer(what)).statusCode;

  static Future<http.Response> _answer(String what) => http.get(Uri.parse('http://127.0.0.1:5011/$what'));
}

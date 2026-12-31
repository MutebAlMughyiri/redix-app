// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:path_provider/path_provider.dart';

import 'pc.dart';
import 'steps.dart';

/// How long the phone gets to open one of its own screens: a file may first have to come from the API.
const _phoneScreenTimeout = Duration(seconds: 30);

const _notepadPackage = 'com.huawei.notepad';
const _noteBody = '$_notepadPackage:id/notetext_textview';
const _pickerRow = 'android:id/title';
const _pickersPlaces = AndroidSelector(contentDescription: 'Show roots');
const _downloads = AndroidSelector(resourceName: _pickerRow, text: 'Downloads');

/// Keeps [bytes] as [name] in the app's own folder on the phone, the one place both the app and the PC can reach, and answers its path.
Future<String> keptInTheAppsFolder(String name, List<int> bytes) async {
  final file = File('${(await getExternalStorageDirectory())!.path}/$name');
  await file.writeAsBytes(bytes);
  return file.path;
}

/// The phone's own screens the app hands over to, met the way a person meets them: every case that shares, prints or picks a file goes through here.
extension PhoneScreens on PatrolIntegrationTester {
  AndroidAutomator get _android => platform.android;

  /// Taps what hands over to one of the phone's own screens, where the app stops drawing, so nothing waits for it to settle.
  Future<void> tapToThePhone(Key key) async {
    await goTo(this(key));
    await this(key).tap(settlePolicy: SettlePolicy.noSettle);
  }

  /// The text the app handed to the phone's share sheet, which holds [part]. Android's own sheet shows it above its apps, and the person backs
  /// out (the CI emulator, findings row 268); HUAWEI's shows its first two lines only, so there it goes to Notepad.
  Future<String> sharedText(String part) async {
    if (await Pc.hasNotepad()) {
      return _textSharedToNotepad();
    }
    final shown = AndroidSelector(textContains: part);
    await _android.waitUntilVisible(shown, timeout: _phoneScreenTimeout);
    final text = (await _android.getNativeViews(shown)).roots.first.text ?? '';
    await _backOutOf(shown);
    return text;
  }

  /// In the phone's share sheet, sends the text to Notepad and answers what Notepad received. The sheet opens half way, its first row of apps
  /// under its Copy, so the person draws it up to reach Notepad. Cancel closes Notepad with no note kept.
  Future<String> _textSharedToNotepad() async {
    await _android.waitUntilVisible(const AndroidSelector(text: 'Copy'), timeout: _phoneScreenTimeout);
    await _android.swipe(from: const Offset(0.5, 0.8), to: const Offset(0.5, 0.2));
    await _android.tap(const AndroidSelector(text: 'Notepad'), timeout: _phoneScreenTimeout);
    await _android.waitUntilVisible(const AndroidSelector(resourceName: _noteBody), timeout: _phoneScreenTimeout);
    final text = await _textOf(_noteBody);
    await _android.tap(const AndroidSelector(contentDescription: 'Cancel', applicationPackage: _notepadPackage));
    await pumpAndSettle();
    return text;
  }

  /// The phone's share sheet opens on a file whose name holds [namePart], and the person backs out of it. The name is found as text, which every
  /// phone's share sheet shows, whichever app draws the sheet (findings row 268: Android 15's is not the system's own).
  Future<void> shareSheetOffers(String namePart) async {
    final shown = AndroidSelector(textContains: namePart);
    await _android.waitUntilVisible(shown, timeout: _phoneScreenTimeout);
    await _backOutOf(shown);
  }

  /// The phone's print screen opens, and the person backs out of it. Its printer choice is found by the word printer, which every Android
  /// version's says: "Select printer" on Android 10, "Select a printer" on Android 15 (findings row 268).
  Future<void> printScreenOpens() async {
    const shown = AndroidSelector(textContains: 'printer', applicationPackage: 'com.android.printspooler');
    await _android.waitUntilVisible(shown, timeout: _phoneScreenTimeout);
    await _backOutOf(shown);
  }

  /// The person taps [key] and backs out of the phone's own file picker, choosing nothing.
  Future<void> picksNothingFromThePhone(Key key) async {
    await tapToThePhone(key);
    await _android.waitUntilVisible(_pickersPlaces, timeout: _phoneScreenTimeout);
    await _backOutOf(_pickersPlaces);
  }

  /// The person taps [key] and, in the phone's own file picker, picks the file [name] holding [bytes] from Downloads.
  Future<void> pickFromThePhone(Key key, String name, List<int> bytes) async {
    await keptInTheAppsFolder(name, bytes);
    await Pc.copyToDownloads(name);
    await tapToThePhone(key);
    await _untilThePhoneAnswers(() => _android.tap(_pickersPlaces, timeout: _phoneScreenTimeout), () => _shows(_downloads));
    await _android.tap(_downloads, timeout: _phoneScreenTimeout);
    await _android.tap(AndroidSelector(resourceName: _pickerRow, text: name), timeout: _phoneScreenTimeout);
    await pumpAndSettle();
  }

  /// The person taps [key], which opens another of the phone's apps over this one, and comes back to it once that app is closed: left open, it comes back over the
  /// app when the next case starts. Nothing is drawn while the other app is in front, so the waits look at the app's own state and not at a frame.
  Future<void> leavesTheAppBy(Key key) async {
    await tapToThePhone(key);
    await _whileTheAppIs(resumed: true);
    expect(tester.binding.lifecycleState, isNot(AppLifecycleState.resumed), reason: '$key opens outside the app');
    await Pc.closeTheAppInFront();
    await platform.mobile.openApp();
    await _whileTheAppIs(resumed: false);
    expect(tester.binding.lifecycleState, AppLifecycleState.resumed, reason: 'the app comes back in front');
    await pumpAndSettle();
  }

  /// Backs out of the phone's screen that shows [shown], back in the app.
  Future<void> _backOutOf(AndroidSelector shown) async {
    await _untilThePhoneAnswers(_android.pressBack, () async => !await _shows(shown));
    await pumpAndSettle();
  }

  /// Does [act] on one of the phone's own screens until it has [answered], at most three times. A screen is in the phone's tree before its
  /// window takes a touch or a key, and one that comes then is dropped ("No new touched window", "Dropping KEY event because there is no
  /// focused window"), so the person does it again once five seconds have passed with nothing changed (redix-api findings row 745).
  Future<void> _untilThePhoneAnswers(Future<void> Function() act, Future<bool> Function() answered) async {
    for (var tries = 0; tries < 3; tries++) {
      await act();
      for (var wait = 0; wait < 10; wait++) {
        if (await answered()) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
  }

  /// Whether the phone's screen in front shows [selector].
  Future<bool> _shows(AndroidSelector selector) async => (await _android.getNativeViews(selector)).roots.isNotEmpty;

  /// Waits, at most 15 seconds, while the app is in front when [resumed], or away when not.
  Future<void> _whileTheAppIs({required bool resumed}) async {
    for (var tries = 0; tries < 60 && (tester.binding.lifecycleState == AppLifecycleState.resumed) == resumed; tries++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  /// After a failed case, closes whichever of the phone's screens it left open, keeping no note, and comes back to the app.
  Future<void> backToTheApp() async {
    await Pc.closeNotepad();
    await platform.mobile.openApp();
  }

  Future<String> _textOf(String resourceName) async {
    String textIn(AndroidNativeView view) => view.resourceName == resourceName ? view.text ?? '' : view.children.map(textIn).where((text) => text.isNotEmpty).firstOrNull ?? '';
    final found = await _android.getNativeViews(null);
    return found.roots.map(textIn).where((text) => text.isNotEmpty).firstOrNull ?? '';
  }
}

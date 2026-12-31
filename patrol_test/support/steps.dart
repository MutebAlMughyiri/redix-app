// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:redix/auth/sign_in_code_screen.dart';
import 'package:redix/auth/session.dart';
import 'package:redix/auth/sign_in_screen.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/main.dart';
import 'package:redix/projects/member_picker.dart';
import 'package:redix/projects/project_settings_card.dart';
import 'package:redix/projects/project_info_screen.dart';
import 'package:redix/projects/projects_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/ui/change_dialog.dart';
import 'package:redix/ui/confirm_dialog.dart';
import 'package:redix/ui/one_field_dialog.dart';
import 'package:redix/ui/part_keys.dart';
import 'package:redix/ui/messages.dart';
import 'package:redix/ui/swipe_to_remove.dart';
import 'package:redix/words/app_language.dart';
import 'package:redix/words/language_switch.dart';
import 'package:redix/words/words.dart';

import 'given.dart';
import 'handed_push.dart';
import 'made_up_invoice.dart';
import 'pc.dart';
import 'report.dart';
import 'package:redix/config/local_config.dart';
import '../../test/support/ui_checks.dart' as checks;
import '../../test/support/ui_checks.dart' show keyedBy;

export '../../test/support/ui_checks.dart' show holdsFocus, keyStartingWith, keyedBy;

/// The app's session while it is open, and whether it is open: every case of a class shares the one open app.
var _session = Session();
var _appIsOpen = false;
var _localConfig = LocalConfig();

/// The steps every case is written in, each finding what it needs by its exact key.
extension Steps on PatrolIntegrationTester {
  /// The words of the screen showing now.
  Words get words => Words.of(tester.element(find.byType(Scaffold).first));

  /// Whether the phone's back has somewhere to go inside the app.
  bool get canGoBack => GoRouter.of(tester.element(find.byType(Scaffold).first)).canPop();

  /// Leaves the app on the sign-in screen, ready for the next case: the first case of a class opens the app, and every other one signs out of the one already open.
  /// A code an earlier case asked for and left unspent is forgotten first, or sign-in would open its screen again (redix-api findings row 445).
  Future<void> startApp() async {
    if (_appIsOpen) {
      await _localConfig.forgetCodeAsked();
      await _backToSignIn();
    } else {
      await _open(forgetsCodeAsked: true);
    }
    if (!_localConfig.showsHomeDetails) {
      await _localConfig.toggleHomeDetails();
    }
    await _localConfig.chooseThemeMode(ThemeMode.light);
    await pumpAndSettle();
    CaseRecord.current.step('Start the app');
  }

  /// Whether the screen showing now is drawn in the dark mode.
  bool get isDark => Theme.of(tester.element(find.byType(Scaffold).first)).brightness == Brightness.dark;

  /// Whether the phone's own setting is dark, whatever the app is drawn in.
  bool get phoneIsDark => MediaQuery.platformBrightnessOf(tester.element(find.byType(Scaffold).first)) == Brightness.dark;

  /// Closes the app's screens and starts it again, for what must be kept for the next start.
  Future<void> restartApp() => _open();

  /// Starts the app again as the phone does, through [main] itself, with nothing of the tests' in it. The case ends with [restartApp], which gives the next one the
  /// tests' own again.
  Future<void> startAsThePhoneDoes() async {
    await pumpWidget(const SizedBox());
    _session.dispose();
    _session = Session();
    await main();
    await pumpAndSettle();
  }

  /// Forgets all the phone keeps of the app's settings and words, as a first start finds it.
  Future<void> forgetTheSettings() async {
    await (await SharedPreferences.getInstance()).clear();
  }

  Future<void> _open({bool forgetsCodeAsked = false}) async {
    if (_appIsOpen) {
      await pumpWidget(const SizedBox());
      _session.dispose();
    }
    // The API's config, as main's start reads it: its limits give each field its maxLength (redix-api #107 R8). Read before the first screen, so no case
    // types into a field the answer has not reached yet.
    await config.restore();
    await config.refresh();
    _session = Session();
    final language = AppLanguage();
    await _session.restore();
    await language.restore();
    _localConfig = LocalConfig();
    await _localConfig.restore();
    if (forgetsCodeAsked) {
      await _localConfig.forgetCodeAsked();
    }
    await pumpWidgetAndSettle(RedixApp(session: _session, language: language, localConfig: _localConfig, capture: CameraWithAPicture(), pushServices: HandedPush.services));
    _appIsOpen = true;
  }

  /// Goes to Settings and signs out with its button, whatever screen the last case stopped on, and turns the app back to English if the case turned it to Arabic.
  Future<void> _backToSignIn() async {
    final context = tester.element(find.byType(Scaffold).first);
    ScaffoldMessenger.of(context).clearSnackBars();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    GoRouter.of(context).go(SharedSettingsScreen.path);
    await pumpAndSettle();
    final signIn = find.byKey(SignInScreen.loginKey);
    final signOut = find.byKey(SharedSettingsScreen.signOutKey);
    await until(() => signIn.evaluate().isNotEmpty || find.byKey(SharedSettingsScreen.whoKey).evaluate().isNotEmpty);
    if (signIn.evaluate().isEmpty) {
      await goTo(this(signOut));
      await signOutFromSettings();
    }
    await reach(this(signIn));
    if (Directionality.of(tester.element(signIn)) == TextDirection.rtl) {
      await this(LanguageSwitch.englishKey).tap();
      await until(() => Directionality.of(tester.element(signIn)) == TextDirection.ltr);
    }
  }

  /// Types [login] on the sign-in screen and asks for its code, returning once the API has answered.
  Future<void> askForCode(String login) async {
    await reach(this(SignInScreen.loginKey));
    await this(SignInScreen.loginKey).enterText(login);
    await goTo(this(SignInScreen.sendCodeKey));
    await this(SignInScreen.sendCodeKey).tap();
    await answered(SignInScreen.sendCodeKey);
  }

  /// Types [code] on the screen it is asked on and sends it, returning once the API has answered.
  Future<void> enterCode(String code) async {
    await reach(this(SignInCodeScreen.codeKey));
    await this(SignInCodeScreen.codeKey).enterText(code);
    await tapOn(SignInCodeScreen.submitKey);
    await answered(SignInCodeScreen.submitKey);
  }

  /// Signs in from the sign-in screen with the code mailed to [email].
  Future<void> signIn(String email) async {
    await askForCode(email);
    await enterCode(await Pc.codeFor(email));
    CaseRecord.current.step('Sign in as $email');
  }

  /// Starts the app and signs [person] in, standing on the project list.
  Future<void> onTheList(Person person) async {
    await startApp();
    await signIn(person.email);
    await reach(this(ProjectsScreen.cardKey(person.projectId)));
  }

  /// Opens the project [projectId] from the list, standing on its home.
  Future<void> openProject(String projectId) async {
    await reach(this(ProjectsScreen.cardKey(projectId)));
    await this(ProjectsScreen.cardKey(projectId)).tap();
    await reach(this(HomeScreen.titleKey));
    CaseRecord.current.step('Open the project $projectId');
  }

  /// Signs [person] in and stands on the home of their project.
  Future<void> onTheHome(Person person) async {
    await onTheList(person);
    await openProject(person.projectId);
  }

  /// Signs [person] in and stands on More info of their project.
  Future<void> onMoreInfo(Person person) async {
    await onTheHome(person);
    await tapOn(HomeScreen.projectInfoKey(person.projectId));
    await reach(this(ProjectInfoScreen.nameKey));
  }

  /// Signs [person] in and opens what [key] leads to from the home of their project.
  Future<void> fromTheHome(Person person, Key key) async {
    await onTheHome(person);
    await tapOn(key);
  }

  /// Signs [person] in and opens the screen at [path] from the project's home, as a Project settings button would, for a screen whose button is grayed until a later
  /// release while its work stays (the owner, 12 Nov 2026): the VAT refund.
  Future<void> openPathFromTheHome(Person person, String path) async {
    await onTheHome(person);
    final card = find.byKey(HomeScreen.cardKey(person.projectId));
    await this(card).waitUntilExists();
    unawaited(GoRouter.of(tester.element(card)).push(path, extra: tester.widget<ProjectSettingsCard>(card).project));
    await pumpAndSettle();
  }

  /// Opens the menu [menu] and chooses [item].
  Future<void> menuChoice(Key menu, Key item) async {
    await tapOn(menu);
    await reach(this(item));
    await this(item).tap();
  }

  /// Types [name] into the dialog showing now and saves it.
  Future<void> saveName(String name) async {
    await reach(this(OneFieldDialog.fieldKey));
    await this(OneFieldDialog.fieldKey).enterText(name);
    await this(ChangeDialog.saveKey).tap();
  }

  /// Waits for the message of [wordKey] at the bottom of the screen, and checks it says [text].
  Future<void> messageSays(String wordKey, String text) => says(messageKeyOf(wordKey).label, text);

  /// Waits for the message of [wordKey] at the bottom of the screen.
  Future<void> messageShows(String wordKey) => this(messageKeyOf(wordKey).label).waitUntilExists();

  /// Signs out from the home of the project [projectId], through Settings.
  Future<void> signOutFromTheHome(String projectId) async {
    await this(HomeScreen.sharedSettingsKey(projectId)).tap();
    await signOutFromSettings();
  }

  /// Signs out from the home and signs [person] in, standing on the home of their project.
  Future<void> switchPersonTo(Person person, {required String projectId}) async {
    await signOutFromTheHome(projectId);
    await signIn(person.email);
    await openProject(person.projectId);
  }

  /// Whether the element keyed [key] sits in its screen's title bar: within the height the screen's app bar takes from the top.
  bool isInTitleBar(Key key) => checks.isInTitleBar(tester, key);

  /// How far down the screen [key] is.
  double topOf(Key key) => tester.getTopLeft(find.byKey(key)).dy;

  /// Drags the handle [handle] down by [distance], as reordering does.
  Future<void> dragDown(Key handle, {double distance = 160}) async {
    await tester.timedDrag(find.byKey(handle), Offset(0, distance), const Duration(milliseconds: 600));
    await pumpAndSettle();
  }

  /// Whether the tick [key] of a permission is ticked.
  bool isTicked(Key key) => tester.widget<CheckboxListTile>(find.byKey(key.body)).value!;

  /// Whether the tick [key] of a permission can be changed.
  bool canTick(Key key) => tester.widget<CheckboxListTile>(find.byKey(key.body)).onChanged != null;

  /// Signs out from Settings, answering the question with yes.
  Future<void> signOutFromSettings() async {
    await tapOn(SharedSettingsScreen.signOutKey);
    await this(ConfirmDialog.confirmKey).tap();
    CaseRecord.current.step('Sign out');
  }

  /// Signs out from the project list, through Settings.
  Future<void> signOutFromTheList() async {
    await this(ProjectsScreen.sharedSettingsKey).tap();
    await signOutFromSettings();
  }

  /// Waits until [isTrue], because what a case waits for changes only once the API has answered.
  Future<void> until(bool Function() isTrue) async {
    for (var tries = 0; tries < 60 && !isTrue(); tries++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await pump();
    }
  }

  /// Waits until the button [key] works again or has left the screen, which is how a form shows the API has answered.
  Future<void> answered(Key key) async {
    final button = find.byKey(key);
    await until(() => button.evaluate().isEmpty || tester.widget<ButtonStyleButton>(button).onPressed != null);
  }

  /// Waits until the text [key] holds [part], and checks it does.
  Future<void> saysContaining(Key key, String part) async {
    final finder = find.byKey(key);
    await until(() => finder.evaluate().isNotEmpty && (tester.widget<Text>(finder).data ?? '').contains(part));
    _expectBuilt(finder, key);
    expect(tester.widget<Text>(finder).data, contains(part));
  }

  /// Waits until the text [key] says [text].
  Future<void> says(Key key, String text) async {
    final finder = find.byKey(key);
    await until(() => finder.evaluate().isNotEmpty && tester.widget<Text>(finder).data == text);
    _expectBuilt(finder, key);
    expect(tester.widget<Text>(finder).data, text);
  }

  /// Fails naming [key] when [finder] finds nothing, rather than with the bare "No element" reading its text would throw.
  void _expectBuilt(Finder finder, Key key) => expect(finder, findsOneWidget, reason: '$key is not on the screen, or not built because the list scrolled past it');

  /// Waits until [finder] finds nothing, because a row leaves only once the API has answered.
  Future<void> gone(PatrolFinder finder) async {
    await until(() => finder.evaluate().isEmpty);
    expect(finder, findsNothing);
  }

  /// What the field [key] holds.
  String typed(Key key) => tester.widget<TextField>(find.byKey(key)).controller!.text;

  /// Whether the button [key] can be pressed.
  bool isEnabled(Key key) => checks.isEnabled(tester, key);

  /// Brings the field [key] into view and types [text] into it.
  Future<void> fill(Key key, String text) async {
    await goTo(this(key));
    await this(key).enterText(text);
    CaseRecord.current.stepOn('Type "$text" into', key);
  }

  /// Types [text] into the field [key] and presses the phone's own Enter, which a field of one line takes as its done key, as a person who typed the last field
  /// does. The keyboard stays open between the two, because a field without it hears no key.
  Future<void> fillAndPressDone(Key key, String text) async {
    await goTo(this(key));
    await this(key).enterText(text, hideKeyboard: false);
    await untilTheAppHasFocus();
    await platform.mobile.sendKeyboardEnter();
    await pumpAndSettle();
    CaseRecord.current.stepOn('Type "$text" and press done in', key);
  }

  /// How long [shown] takes to be built once [tapped] is tapped, counted from the tap and looked at frame by frame, so the time holds no wait of the
  /// steps' own (redix-api #1 AC-N05); 30 seconds at most. [tapped] is brought into view first.
  Future<Duration> timeFromTap(Key tapped, Finder shown) async {
    await goTo(this(tapped));
    final clock = Stopwatch()..start();
    await tester.tap(find.byKey(tapped));
    while (shown.evaluate().isEmpty && clock.elapsed < const Duration(seconds: 30)) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    return clock.elapsed;
  }

  /// Brings [key] into view and taps it.
  Future<void> tapOn(Key key) async {
    await goTo(this(key));
    await this(key).tap();
    CaseRecord.current.stepOn('Tap', key);
  }

  /// Opens the [MemberPicker] keyed [pickerKey] and chooses [id] in its list; nobody when that is empty.
  Future<void> chooseMember(Key pickerKey, String id) async {
    await tapOn(pickerKey.field);
    await pumpAndSettle();
    await tester.tap(find.byKey(MemberPicker.optionKey(id).title).hitTestable());
    await pumpAndSettle();
    CaseRecord.current.stepOn('Choose $id in', pickerKey);
  }

  /// The pages of the home's Project settings, four buttons each, swiped sideways and going round (the owner, 11 Nov 2026).
  Finder get projectSettingPages => keyedBy(HomeScreen.settingsPagesKey);

  /// How many pages the home's Project settings have, as many as their dots; none where they are not on screen.
  int get projectSettingPageCount =>
      find.byWidgetPredicate((widget) => widget.key is ValueKey<String> && (widget.key! as ValueKey<String>).value.startsWith('home.settingsDot.')).evaluate().length;

  /// What brings [finder] into view: the Project settings' card for one of their buttons, since scrolling the button would also turn the pages; else [finder] itself.
  Finder _scrolledFor(Finder finder) => find.descendant(of: projectSettingPages, matching: finder).evaluate().isNotEmpty ? projectSettingPages : finder;

  /// Swipes the home's Project settings one page on, toward the start of the reading line, as a person does.
  Future<void> swipeProjectSettings() async {
    await tester.ensureVisible(projectSettingPages);
    await pumpAndSettle();
    final width = tester.getSize(projectSettingPages).width;
    final rightToLeft = Directionality.of(tester.element(projectSettingPages)) == TextDirection.rtl;
    await tester.drag(projectSettingPages, Offset((rightToLeft ? width : -width) * 0.8, 0));
    await pumpAndSettle();
  }

  /// Swipes the home's Project settings round until [finder] shows; nothing when it shows already or no Project settings are on screen.
  Future<void> _swipeTo(Finder finder) async {
    for (var page = 1; page < projectSettingPageCount && finder.evaluate().isEmpty; page++) {
      await swipeProjectSettings();
    }
  }

  /// Whether any page of the home's Project settings holds the button keyed [key]: looks at every page, as many as their dots, and stands where it stops.
  Future<bool> anyProjectSettingPage(Key key) async {
    await _swipeTo(find.byKey(key));
    return find.byKey(key).evaluate().isNotEmpty;
  }

  /// The list a step scrolls: the first that scrolls up and down, since the text field of a search line above a list scrolls sideways (redix-app #104), and that a touch
  /// reaches, so with a sheet open it is the sheet's list, not the one behind it (findings row 480).
  Finder get scrolledList => find.byWidgetPredicate((widget) => widget is Scrollable && axisDirectionToAxis(widget.axisDirection) == Axis.vertical).hitTestable().first;

  /// Brings [finder] into view, above or below what shows now: one not built yet is further down the list, still being read, or on another page of the
  /// Project settings. A list is read down a screen at a time until [finder] is built, as far as the Permissions screen's tables at its bottom, and then
  /// brought into view wherever it stands, so a form that fills once its lists answer, read only, is reached too (findings row 782).
  Future<void> goTo(PatrolFinder finder) async {
    await pumpAndSettle();
    await _swipeTo(finder);
    if (finder.evaluate().isEmpty) {
      await scrollUntilExists(finder: finder, view: scrolledList, delta: 300, maxScrolls: 30);
    }
    for (var attempt = 0; attempt < 10 && finder.hitTestable().evaluate().isEmpty; attempt++) {
      await tester.ensureVisible(_scrolledFor(finder));
      await pumpAndSettle();
      if (finder.hitTestable().evaluate().isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  /// Scrolls up to [finder], which a long list stopped building once it was scrolled past.
  Future<void> goUpTo(PatrolFinder finder) async {
    await pumpAndSettle();
    if (finder.evaluate().isEmpty) {
      await finder.scrollTo(view: scrolledList, scrollDirection: AxisDirection.up);
    }
  }

  /// Waits for [finder], and brings it into view: a phone 360 points wide shows less than the emulator.
  Future<void> reach(PatrolFinder finder) async {
    await pumpAndSettle();
    await _swipeTo(finder);
    await finder.waitUntilExists();
    await pumpAndSettle();
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(_scrolledFor(finder));
      await pumpAndSettle();
    }
  }

  /// The id [read] learns from the API, Given.idNamed, of what a case named, once a dialog still saving has closed, with its element keyed [prefix] and that id brought into
  /// view: a case learns an id from the API and finds the element by its key, never by the text it shows (findings row 236).
  Future<String> idOf(String prefix, Future<String> Function() read) async {
    await until(() => find.byKey(ChangeDialog.dialogKey).evaluate().isEmpty);
    await pumpAndSettle();
    final id = await read();
    final keyed = this(Key('$prefix$id'));
    if (keyed.evaluate().isEmpty) {
      await keyed.scrollTo(view: scrolledList);
    }
    await keyed.waitUntilExists();
    return id;
  }

  /// Swipes the row keyed [rowKey] from its end toward its start by [share] of its width, as removing it does, in whichever language the phone reads.
  Future<void> swipeToAsk(Key rowKey, {double share = 0.8}) async {
    final row = find.byKey(rowKey.swipe);
    await goTo(this(row));
    expectRedBar(rowKey);
    final distance = tester.getSize(row).width * share;
    await tester.drag(row, Offset(Directionality.of(tester.element(row)) == TextDirection.rtl ? distance : -distance, 0));
    await pumpAndSettle();
  }

  /// Swipes the row [rowKey] and confirms in the row what it asks, removing it (redix-api #119: a swipe asks in place, never in a window).
  Future<void> swipeAway(Key rowKey) async {
    await swipeToAsk(rowKey);
    await tapOn(rowKey.confirm);
  }

  /// The row [rowKey], which can be removed, shows its red bar on screen, along the end edge of its card: the right in English, the left in Arabic (redix-app #88).
  void expectRedBar(Key rowKey) {
    const reason = 'a row that can be removed shows its red bar (redix-app #88)';
    final bar = find.byKey(rowKey.bar);
    expect(bar, findsOneWidget, reason: reason);
    final barRect = tester.getRect(bar);
    final cardRect = tester.getRect(find.byKey(rowKey.card));
    final screen = Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
    final endEdge = Directionality.of(tester.element(bar)) == TextDirection.rtl ? barRect.left - cardRect.left : cardRect.right - barRect.right;
    expect(barRect.width, SwipeToRemove.barWidth, reason: reason);
    expect(barRect.height, greaterThan(0), reason: reason);
    expect(endEdge.abs(), lessThan(1), reason: reason);
    expect(barRect.top >= cardRect.top - 1 && barRect.bottom <= cardRect.bottom + 1, isTrue, reason: reason);
    expect(screen.contains(barRect.center), isTrue, reason: reason);
  }

  /// Pulls the list showing now down from its top, which reads it again: it is flung back to the top first, as a thumb does, since a pull reads only when it starts
  /// there.
  Future<void> pullDown() async {
    await pumpAndSettle();
    final list = tester.state<ScrollableState>(scrolledList).position;
    for (var fling = 0; fling < 20 && list.extentBefore > 0; fling++) {
      await tester.fling(scrolledList, const Offset(0, 2000), 4000);
      await pumpAndSettle();
    }
    await tester.fling(scrolledList, const Offset(0, 500), 1200);
    await pumpAndSettle();
  }

  /// Takes a guide's picture with the keyboard closed, because under Patrol it stays up once a field was typed in, even after the field loses focus.
  Future<void> picture(String name) async {
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await pumpAndSettle();
    await takeNativeScreenshot(name);
  }

  /// Keeps [number] as the person's number of rows (redix-api #235 R9), in Settings opened from the home of [projectId], and comes back to the home once the
  /// dialog has closed.
  Future<void> keepNumberOfRows(String projectId, int number) async {
    await tapOn(HomeScreen.sharedSettingsKey(projectId));
    await tapOn(SharedSettingsScreen.numberOfRowsKey);
    await this(SharedSettingsScreen.numberOfRowsFieldKey).enterText('$number');
    await this(ChangeDialog.saveKey).tap();
    await until(() => find.byKey(ChangeDialog.dialogKey).evaluate().isEmpty);
    await back();
    await reach(this(HomeScreen.titleKey));
  }

  /// Waits, at most 30 seconds, until the app's window has the phone's focus, which a key the phone sends it needs: one sent before is dropped
  /// (redix-api findings row 745). Flutter's Android embedding tells that focus as the app's lifecycle, resumed with it and inactive without.
  Future<void> untilTheAppHasFocus() async {
    await until(() => tester.binding.lifecycleState == AppLifecycleState.resumed);
    expect(tester.binding.lifecycleState, AppLifecycleState.resumed, reason: 'the app has the phone\'s focus before the phone sends it a key');
  }

  /// Goes back a screen with the phone's own back, the keyboard closed first, since while it is open back only closes it.
  Future<void> back() async {
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    await pumpAndSettle();
    await untilTheAppHasFocus();
    await platform.android.pressBack();
    await pumpAndSettle();
    CaseRecord.current.step('Back');
  }
}

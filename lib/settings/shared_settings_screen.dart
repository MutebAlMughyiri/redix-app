// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../auth/session.dart';
import '../config/local_config.dart';
import '../history/my_history_screen.dart';
import '../projects/project.dart';
import '../projects/projects.dart';
import '../projects/projects_screen.dart';
import '../projects/registered_projects_screen.dart';
import '../ui/api_list_body.dart';
import '../ui/app_color.dart';
import '../ui/confirm_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/app_language.dart';
import '../words/language_switch.dart';
import '../legal/legal_page.dart';
import '../words/words.dart';
import 'daily_notice.dart';
import 'daily_notice_dialog.dart';
import 'default_project_sheet.dart';
import 'email_choices.dart';
import 'emails_dialog.dart';
import 'my_email_code_dialog.dart';
import 'my_details_dialog.dart';
import 'my_email_dialog.dart';
import '../format/parts_line.dart';
import '../users/person_rules.dart';
import '../ui/refusal_text.dart';
import '../ui/app_version.dart';

/// Settings (الإعدادات), all on one screen (the owner, 9 Nov 2026): who is signed in, the way back to the project list, the default project, the registered projects for the
/// admin, the language (UC-004), the appearance (redix-app #87, #97), how many entries the home shows at a time (redix-app #105), signing in with fingerprint or face (UC-011),
/// «اسمي وجوالي», the user's own name and mobile (redix-api #190 R2, D12), «بريدي», their own email changed with a code to the new address (redix-api #127, AC-56.1), and signing
/// out (UC-062), each in its own border (the owner, 10 Nov 2026: "i like borders for each component"). A project's own screens open from its home.
class SharedSettingsScreen extends StatefulWidget {
  /// The screen for the user signed in through [session], opened from [project], whose [projects] the default is chosen among, switching [language] and the mode kept in
  /// [localConfig].
  const SharedSettingsScreen({super.key, required this.session, required this.projects, required this.project, required this.language, required this.localConfig, required this.dailyNotice, required this.emailChoices});

  /// Whether the person is told of the day's withdrawals, and when, read as the screen opens (redix-api #121 R5).
  final DailyNotice dailyNotice;

  /// Which notices also reach the person by email, read as the screen opens (redix-api #124 R7).
  final EmailChoices emailChoices;

  /// The language choice it changes.
  final AppLanguage language;

  /// This phone's choices, where the appearance and the entries shown are kept.
  final LocalConfig localConfig;

  /// The session that says who is signed in and what they may do, and that it signs out of.
  final Session session;

  /// The user's projects, among which the default is chosen.
  final Projects projects;

  /// The project it was opened from, whose role name shows under the user's name; [Project.none] from the project list.
  final Project project;

  /// The screen's route.
  static const path = '/shared-settings';

  /// Who is signed in: their name over their email and, opened from a project, what they are called there.
  static const whoKey = Key('sharedSettings.who');

  /// What Settings shows under its title, which scrolls.
  static const bodyKey = Key('sharedSettings.body');

  /// The way back to the project list.
  static const switchProjectKey = Key('sharedSettings.switchProject');

  /// The way into the registered projects, for whoever approves them.
  static const registeredKey = Key('sharedSettings.registered');

  /// The way into the choice of the default project.
  static const defaultProjectKey = Key('sharedSettings.defaultProject');

  /// The heading over the choice of the language.
  static const languageKey = Key('sharedSettings.language');

  /// The heading over the choice of the appearance.
  static const appearanceKey = Key('sharedSettings.appearance');

  /// The choice of the appearance for this phone: System, Light or Dark.
  static const themeChoiceKey = Key('sharedSettings.themeChoice');

  /// The System choice, light or dark as the phone is.
  static const themeSystemKey = Key('sharedSettings.themeSystem');

  /// The Light choice.
  static const themeLightKey = Key('sharedSettings.themeLight');

  /// The Dark choice.
  static const themeDarkKey = Key('sharedSettings.themeDark');

  /// The row of how many entries the home shows at a time (redix-app #105).
  static const entriesShownKey = Key('sharedSettings.entriesShown');

  /// The choice of that number, from 5 to 20.
  static const entriesShownChoiceKey = Key('sharedSettings.entriesShownChoice');

  /// The number [count] among the choices.
  static Key entriesShownOptionKey(int count) => Key('sharedSettings.entriesShown.$count');

  /// The switch that turns fingerprint or face on and off for this phone.
  static const biometricsKey = Key('sharedSettings.biometrics');

  /// The line that says why fingerprint or face did not change.
  static const biometricsMessageKey = Key('sharedSettings.biometricsMessage');

  /// «تنبيه سحوبات اليوم», its time or Off under it, opening its dialog (redix-api #121 R5).
  static const dailyNoticeKey = Key('sharedSettings.dailyNotice');

  /// What the day's notice is for, in its dialog.
  static const dailyNoticeExplainKey = Key('sharedSettings.dailyNoticeExplain');

  /// Whether the person is told, on or off, in its dialog.
  static const dailyNoticeOnKey = Key('sharedSettings.dailyNoticeOn');

  /// The time they are told at, which opens the phone's clock, in its dialog.
  static const dailyNoticeAtKey = Key('sharedSettings.dailyNoticeAt');

  /// «البريد الإلكتروني», how many kinds are mailed under it, opening its dialog (redix-api #124 R7).
  static const emailsKey = Key('sharedSettings.emails');

  /// What the email choices are for, in their dialog.
  static const emailsExplainKey = Key('sharedSettings.emailsExplain');

  /// Why only the welcome is mailed while the address is unproven, in their dialog (UC-077 R4).
  static const emailsNotProvenKey = Key('sharedSettings.emailsNotProven');

  /// The switch of the bell's [kind], named as the bell names it, in the email choices' dialog.
  static Key emailKindKey(String kind) => Key('sharedSettings.emails.$kind');

  /// «اسمي وجوالي»: the user's name and mobile, and the way to change them (redix-api #190 R2, D12).
  static const myDetailsKey = Key('sharedSettings.myDetails');

  /// The name, in «اسمي وجوالي».
  static const myNameKey = Key('sharedSettings.myName');

  /// The mobile, in «اسمي وجوالي».
  static const myMobileKey = Key('sharedSettings.myMobile');

  /// «بريدي»: the user's email, and the way to change it (redix-api #127, AC-56.1).
  static const myEmailKey = Key('sharedSettings.myEmail');

  /// The new address, in «بريدي»'s first step.
  static const myEmailFieldKey = Key('sharedSettings.myEmailField');

  /// The sentence naming the address the code went to, in «بريدي»'s second step.
  static const myEmailSentToKey = Key('sharedSettings.myEmailSentTo');

  /// The code, in «بريدي»'s second step.
  static const myEmailCodeKey = Key('sharedSettings.myEmailCode');

  /// The line under it that counts the code's time down, and then says it has expired (redix-api findings row 508).
  static const myEmailTimerKey = Key('sharedSettings.myEmailCodeTimer');

  /// The way into «سجلي», one's own login's history (redix-api #86).
  static const myHistoryKey = Key('sharedSettings.myHistory');

  /// The row that signs out, after asking.
  static const signOutKey = Key('sharedSettings.signOut');

  /// Flutter's own page of the licences of the packages the app ships (redix-api #143 R8).
  static const licensesKey = Key('legal.licenses');

  @override
  State<SharedSettingsScreen> createState() => _SharedSettingsScreenState();
}

class _SharedSettingsScreenState extends State<SharedSettingsScreen> {
  var _biometricsMessage = '';

  @override
  void initState() {
    super.initState();
    widget.dailyNotice.loadOnOpen();
    widget.emailChoices.loadOnOpen();
  }

  /// Nothing waits on the prompt, because a cancelled one may never answer: the switch can always be tapped again.
  Future<void> _setBiometrics(bool on) async {
    final refusal = await widget.session.setBiometrics(on: on, words: Words.of(context));
    if (mounted) {
      setState(() => _biometricsMessage = refusal);
    }
  }

  /// The new address first; once its code is sent, the code (AC-56.1).
  Future<void> _changeMyEmail() async {
    var sentTo = '';
    await showDialog<void>(context: context, builder: (_) => MyEmailDialog(session: widget.session, onSent: (email) => sentTo = email));
    if (sentTo.isNotEmpty && mounted) {
      await showDialog<void>(context: context, builder: (_) => MyEmailCodeDialog(session: widget.session, email: sentTo));
    }
  }

  void _askToSignOut() {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: words.myAccountSignOutQuestion,
        explanation: words.myAccountSignOutExplain,
        confirmLabel: words.myAccountSignOut,
        onConfirm: widget.session.signOut,
      ),
    );
  }

  /// One component of the screen, in its own border, as the rows of every list in the app.
  Widget _bordered(List<Widget> parts) => Card.outlined(
    margin: const EdgeInsets.only(bottom: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: parts),
  );

  Widget _row(Key key, String title, VoidCallback onTap, {String subtitle = '', String reason = ''}) => _bordered([
    ListTile(
      key: key,
      enabled: reason.isEmpty,
      title: Text(title, key: key.title),
      subtitle: subtitle.isEmpty && reason.isEmpty ? null : Text(partsLine([subtitle, reason]), key: key.subtitle),
      trailing: Icon(Icons.chevron_right, key: key.trailing),
      onTap: onTap,
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final session = widget.session;
    return Scaffold(
      appBar: AppBar(title: Text(words.sharedSettingsTitle, key: ScreenTitle.titleKey)),
      body: ListenableBuilder(
        listenable: Listenable.merge([session, widget.projects, widget.localConfig, widget.dailyNotice, widget.emailChoices]),
        builder: (context, _) => ListView(
          key: SharedSettingsScreen.bodyKey,
          padding: ApiListBody.padding,
          children: [
            _bordered([
              ListTile(
                key: SharedSettingsScreen.whoKey,
                title: Text(session.displayName, key: SharedSettingsScreen.whoKey.title),
                subtitle: Text(partsLine([emailBeside(session.displayName, session.email), widget.projects.latest(widget.project).roleName]), key: SharedSettingsScreen.whoKey.subtitle),
              ),
            ]),
            _row(SharedSettingsScreen.switchProjectKey, words.sharedSettingsSwitchProject, () => context.push(ProjectsScreen.path)),
            _row(SharedSettingsScreen.defaultProjectKey, words.sharedSettingsDefaultProject, () => DefaultProjectSheet.show(context, session, widget.projects)),
            _row(
              SharedSettingsScreen.registeredKey,
              words.registeredTitle,
              () => context.push(RegisteredProjectsScreen.path),
              reason: session.may(Permission.approveProjects) ? '' : Permission.approveProjects.lackedIn(words),
            ),
            _bordered([
              ListTile(
                key: SharedSettingsScreen.languageKey,
                title: Text(words.myAccountLanguage, key: SharedSettingsScreen.languageKey.title),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: LanguageSwitch(language: widget.language)),
            ]),
            _bordered([
              ListTile(
                key: SharedSettingsScreen.appearanceKey,
                title: Text(words.sharedSettingsAppearance, key: SharedSettingsScreen.appearanceKey.title),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SegmentedButton<ThemeMode>(
                  key: SharedSettingsScreen.themeChoiceKey,
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(words.sharedSettingsThemeSystem, key: SharedSettingsScreen.themeSystemKey)),
                    ButtonSegment(value: ThemeMode.light, label: Text(words.sharedSettingsThemeLight, key: SharedSettingsScreen.themeLightKey)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(words.sharedSettingsThemeDark, key: SharedSettingsScreen.themeDarkKey)),
                  ],
                  selected: {widget.localConfig.themeMode},
                  onSelectionChanged: (chosen) => widget.localConfig.chooseThemeMode(chosen.single),
                ),
              ),
            ]),
            _bordered([
              ListTile(
                key: SharedSettingsScreen.entriesShownKey,
                title: Text(words.sharedSettingsEntriesShown, key: SharedSettingsScreen.entriesShownKey.title),
                subtitle: Text(words.sharedSettingsEntriesShownHint, key: SharedSettingsScreen.entriesShownKey.subtitle),
                trailing: DropdownButton<int>(
                  key: SharedSettingsScreen.entriesShownChoiceKey,
                  value: widget.localConfig.entriesShown,
                  items: [
                    for (final count in LocalConfig.entriesShownChoices)
                      DropdownMenuItem(key: SharedSettingsScreen.entriesShownOptionKey(count), value: count, child: Text('$count', key: SharedSettingsScreen.entriesShownOptionKey(count).title)),
                  ],
                  selectedItemBuilder: (_) => [for (final count in LocalConfig.entriesShownChoices) Text('$count')],
                  onChanged: (count) => widget.localConfig.chooseEntriesShown(count ?? widget.localConfig.entriesShown),
                ),
              ),
            ]),
            _bordered([
              SwitchListTile(
                key: SharedSettingsScreen.biometricsKey,
                title: Text(words.signInFingerprint, key: SharedSettingsScreen.biometricsKey.title),
                subtitle: Text(words.biometricsHint, key: SharedSettingsScreen.biometricsKey.subtitle),
                value: session.usesBiometrics,
                onChanged: _setBiometrics,
              ),
              if (_biometricsMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: refusalText(context, words.text(_biometricsMessage), SharedSettingsScreen.biometricsMessageKey),
                ),
            ]),
            _row(
              SharedSettingsScreen.dailyNoticeKey,
              words.dailyNoticeTitle,
              () => showDialog<void>(context: context, builder: (_) => DailyNoticeDialog(notice: widget.dailyNotice)),
              subtitle: widget.dailyNotice.waitsForItsFirstAnswer ? '' : widget.dailyNotice.value.lineIn(words),
            ),
            _row(
              SharedSettingsScreen.emailsKey,
              words.emailsTitle,
              () => showDialog<void>(context: context, builder: (_) => EmailsDialog(choices: widget.emailChoices)),
              subtitle: widget.emailChoices.waitsForItsFirstAnswer ? '' : widget.emailChoices.value.lineIn(words),
            ),
            _row(
              SharedSettingsScreen.myDetailsKey,
              words.settingsMyDetails,
              () => showDialog<void>(context: context, builder: (_) => MyDetailsDialog(session: session)),
              subtitle: partsLine([session.displayName, session.mobile]),
            ),
            _row(SharedSettingsScreen.myEmailKey, words.settingsMyEmail, _changeMyEmail, subtitle: session.email),
            _row(SharedSettingsScreen.myHistoryKey, words.historyMyTitle, () => context.push(MyHistoryScreen.path, extra: widget.project)),
            _row(LegalPage.privacy.key, words.text(LegalPage.privacy.wordKey), LegalPage.privacy.open),
            _row(LegalPage.terms.key, words.text(LegalPage.terms.wordKey), LegalPage.terms.open),
            _row(SharedSettingsScreen.licensesKey, words.legalLicenses, () => showLicensePage(context: context)),
            _bordered([
              ListTile(
                key: SharedSettingsScreen.signOutKey,
                textColor: AppColor.refusal.of(context),
                title: Text(words.myAccountSignOut, key: SharedSettingsScreen.signOutKey.title),
                onTap: _askToSignOut,
              ),
            ]),
            const AppVersion(),
          ],
        ),
      ),
    );
  }
}

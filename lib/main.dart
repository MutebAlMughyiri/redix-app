// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

import 'api/api.dart';
import 'app_routes.dart';
import 'projects/project_cache.dart';
import 'attachments/phone_files.dart';
import 'attachments/picked_file.dart';
import 'auth/session.dart';
import 'config/network_inspector.dart';
import 'api/gzipped_client.dart';
import 'notifications/notifications.dart';
import 'offline/no_connection_line.dart';
import 'offline/outbox.dart';
import 'projects/projects.dart';
import 'words/app_language.dart';
import 'words/no_words_screen.dart';
import 'words/words.dart';
import 'config/app_config.dart';
import 'config/local_config.dart';
import 'ui/app_theme.dart';
import 'launcher/launcher_add_entry.dart';
import 'notifications/notification_opening.dart';
import 'notifications/notification_row.dart';
import 'push/push_service.dart';
import 'push/pushes.dart';

/// Starts the app with every call through one [callsClient], made once so its connection to the API is reused (redix-api findings row 557), which
/// keeps each call in Netoscope in a build whose config file turns `NETWORK_INSPECTOR` on (qa's), each body over 1 KB gzipped (GzippedClient,
/// redix-api #232).
Future<void> main() {
  final calls = GzippedClient(callsClient());
  return http.runWithClient(_start, () => calls);
}

/// Starts the app with the session and the language kept from an earlier start, if any. An app built without its environment's config
/// file stops here, rather than calling an address nobody chose.
Future<void> _start() async {
  if (apiBaseUrl.isEmpty) {
    throw StateError('No API address: build with --dart-define-from-file=config/<environment>.json, which sets API_BASE_URL.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  // A release build writes nothing to the device's log, where any app with the log's access could read which call failed and why (MASVS
  // STORAGE-2, redix-api findings row 431); debug and profile builds keep it for whoever builds the app.
  if (kReleaseMode) {
    debugPrint = (message, {wrapWidth}) {};
  }
  final session = Session();
  final language = AppLanguage();
  final localConfig = LocalConfig();
  await config.restore();
  unawaited(config.refresh());
  // The session, the language and the phone's choices each read a store of their own, so they are read at once (redix-api #232).
  await Future.wait([session.restore(), language.restore(), localConfig.restore()]);
  runApp(RedixApp(session: session, language: language, localConfig: localConfig));
}

/// The app: its theme, its languages, and its screens. Without a session every screen leads to sign-in.
class RedixApp extends StatefulWidget {
  /// The app, signed in through [session], shown in [language], keeping this phone's choices in [localConfig], reaching the phone's camera and files through [capture], and reached by
  /// [pushServices] while closed.
  const RedixApp({super.key, required this.session, required this.language, required this.localConfig, this.capture = const PhoneFiles(), this.pushServices = Pushes.phoneServices});

  /// The signed-in session the screens depend on.
  final Session session;

  /// The language the user chose; the phone's while none is chosen.
  final AppLanguage language;

  /// What this phone keeps of its own choices.
  final LocalConfig localConfig;

  /// The phone's camera and files.
  final PhoneFiles capture;

  /// The services that push the bell's notifications to the phone.
  final List<PushService> pushServices;

  @override
  State<RedixApp> createState() => _RedixAppState();
}

class _RedixAppState extends State<RedixApp> {
  /// The two looks, built once rather than at each build of the root (redix-api #160 A10).
  static final _lightTheme = appThemeOf(Brightness.light);
  static final _darkTheme = appThemeOf(Brightness.dark);

  var _wordsAttempt = 0;

  late final StreamSubscription<PickedFile> _sharing;

  /// Renews the session and reads the config each time the app comes back to the screen, so it learns soon what changed while it was away (redix-api #126 R6,
  /// redix-app #129 R3).
  late final AppLifecycleListener _lifecycle;
  late final _projects = Projects(widget.session);
  late final _outbox = Outbox(widget.session, widget.session.requests.store);
  late final _notifications = Notifications(widget.session);
  late final _routes = AppRoutes(
    session: widget.session,
    language: widget.language,
    localConfig: widget.localConfig,
    capture: widget.capture,
    projects: _projects,
    notifications: _notifications,
    outbox: _outbox,
    cache: ProjectCache(widget.session, _outbox),
  );
  late final _pushes = Pushes(widget.session, widget.pushServices, onArrival: () => unawaited(_notifications.load()), onTap: _openTold);

  @override
  void initState() {
    super.initState();
    unawaited(_outbox.start());
    _sharing = widget.capture.shared().listen(_routes.openShared);
    _lifecycle = AppLifecycleListener(onResume: _renew);
    unawaited(LauncherAddEntry.listen(_routes.router.go));
    unawaited(_pushes.start());
    widget.session.access.addListener(_forgetEntriesOnceClosed);
  }

  /// Opens what a tapped push is about, once the projects are read (redix-app #52 R3, R4).
  Future<void> _openTold(NotificationRow row) async {
    await _projects.load();
    row.open(_routes.router, _notifications, _projects);
  }

  /// What speaks the app's language outside it: the icon's menu and the widget (redix-app #86 R5), the pushes (redix-app #52 R12), and the API,
  /// which answers in it (redix-api findings row 660).
  void _tellOutside(String language, Words words) {
    unawaited(LauncherAddEntry.showWords(words));
    widget.session.requests.speak(language);
    _pushes.speak(language);
  }

  /// On coming back to the screen, renews the session and reads the config again, which may now require a newer build (redix-app #129 R3, D4).
  void _renew() {
    unawaited(widget.session.renew());
    unawaited(config.refresh());
  }

  /// Empties the home-screen widget's rows however the session ends, signed out or refused (redix-app #86 R10).
  void _forgetEntriesOnceClosed() {
    if (!widget.session.isOpen) {
      unawaited(LauncherAddEntry.forgetEntries());
    }
  }

  @override
  void dispose() {
    unawaited(_sharing.cancel());
    widget.session.access.removeListener(_forgetEntriesOnceClosed);
    _lifecycle.dispose();
    _pushes.dispose();
    _routes.dispose();
    _outbox.dispose();
    super.dispose();
  }

  /// Loads the words again: the no-network screen's retry, and newer words fetched in the background (findings row 133).
  void _reloadWords() {
    if (mounted) {
      setState(() => _wordsAttempt++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.language, widget.localConfig]),
      builder: (context, _) => MaterialApp.router(
        routerConfig: _routes.router,
        locale: widget.language.locale,
        onGenerateTitle: (context) => Words.of(context).appTitle,
        localizationsDelegates: [
          WordsDelegate(_wordsAttempt, onRefreshed: _reloadWords, onLoaded: _tellOutside),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [for (final language in Words.languages) Locale(language)],
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: widget.localConfig.themeMode,
        builder: (context, child) => withInspectorButton(
          Words.of(context).isEmpty
              ? NoWordsScreen(onRetry: _reloadWords)
              : NoConnectionLine(connection: widget.session.requests.connection, child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}

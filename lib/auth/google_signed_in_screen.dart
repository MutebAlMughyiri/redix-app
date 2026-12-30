// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../config/local_config.dart';
import 'sign_in.dart';
import 'sign_in_screen.dart';

/// Where REDIX's page after Google sends the phone back (redix-api #188 R8): it trades the code its link brought for a session, then goes to sign-in, which opens the
/// app as after any sign-in, or says why not.
class GoogleSignedInScreen extends StatefulWidget {
  /// The screen finishing through [signIn] the sign-in with Google from [link], the app's own link that brought the code, on the install [localConfig] names.
  const GoogleSignedInScreen({super.key, required this.signIn, required this.link, required this.localConfig});

  /// The ways into the session the sign-in opens.
  final SignIn signIn;

  /// The app's own link REDIX's page sent the phone to.
  final Uri link;

  /// What this phone keeps of its own choices, its install among them.
  final LocalConfig localConfig;

  /// The screen's route, the path of the app's own link.
  static const path = '/google-signed-in';

  /// The wheel shown while the code is traded.
  static const progressKey = Key('googleSignedIn.progress');

  @override
  State<GoogleSignedInScreen> createState() => _GoogleSignedInScreenState();
}

class _GoogleSignedInScreenState extends State<GoogleSignedInScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
  }

  /// Trades the code once the first frame is drawn, the first moment the screen may read the language it shows.
  Future<void> _finish() async {
    await widget.signIn.finishGoogleSignIn(widget.link, widget.localConfig.install, Localizations.localeOf(context).languageCode);
    if (mounted) {
      context.go(SignInScreen.path);
    }
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator(key: GoogleSignedInScreen.progressKey)));
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:huawei_push/huawei_push.dart' as huawei;

/// A service that reaches a phone while REDIX is closed (redix-api #53 R5). This file alone imports Google's and Huawei's packages.
abstract interface class PushService {
  /// Its name in the API.
  String get name;

  /// True when the app was built with its keys: the config of a build decides, as it decides the API's address.
  bool get isBuilt;

  /// Readies it, before anything else is asked of it.
  Future<void> start();

  /// Asks for what reaches this phone, which comes on [tokens]. An error on a phone without the service.
  Future<void> register();

  /// What reaches this phone: each answer to [register], and each that replaces the one before.
  Stream<String> get tokens;

  /// Rings at each push that arrives while the app is open, which shows no banner (R13).
  Stream<void> get arrivals;

  /// The bell row each tapped push carries, as JSON, the push that opened the app first (R3, R4).
  Stream<String> get taps;
}

/// Firebase Cloud Messaging, for a phone with Google's services. Its token is the Firebase installation ID, which the Android manifest turns on.
class GooglePush implements PushService {
  /// Firebase as this build's config names it.
  const GooglePush();

  static const _app = String.fromEnvironment('FIREBASE_APP');
  static const _key = String.fromEnvironment('FIREBASE_KEY');

  @override
  String get name => 'firebase';

  @override
  bool get isBuilt => _key.isNotEmpty;

  /// The sender is the second part of the app's id, `1:<sender>:android:<hash>`.
  @override
  Future<void> start() => Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: _key,
      appId: _app,
      messagingSenderId: _app.split(':')[1],
      projectId: const String.fromEnvironment('FIREBASE_PROJECT'),
    ),
  );

  /// Android 13 and later are asked for permission to notify first, once, on a phone without Google's services too (R14).
  @override
  Future<void> register() async {
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      await FirebaseMessaging.instance.requestPermission();
    }
    await FirebaseMessaging.instance.register();
  }

  @override
  Stream<String> get tokens => FirebaseMessaging.instance.onRegistered;

  @override
  Stream<void> get arrivals => FirebaseMessaging.onMessage;

  @override
  Stream<String> get taps async* {
    final opened = await FirebaseMessaging.instance.getInitialMessage();
    yield* Stream.fromIterable([?opened]).map(_rowOf);
    yield* FirebaseMessaging.onMessageOpenedApp.map(_rowOf);
  }

  static String _rowOf(RemoteMessage message) => message.data['row'] as String? ?? '';
}

/// Huawei Push Kit, for a Huawei phone without Google's services. The app's id reaches it through the Android manifest.
class HuaweiPush implements PushService {
  /// Push Kit as this build's config names it.
  const HuaweiPush();

  @override
  String get name => 'huawei';

  @override
  bool get isBuilt => const String.fromEnvironment('HUAWEI_APP').isNotEmpty;

  /// Stops the package reporting its own use to Huawei, which REDIX has no need of; the package does it and never answers, so it is not waited for.
  @override
  Future<void> start() async => unawaited(huawei.Push.disableLogger());

  /// A phone without Push Kit says so on [tokens].
  @override
  Future<void> register() async => huawei.Push.getToken('');

  @override
  Stream<String> get tokens => huawei.Push.getTokenStream;

  @override
  Stream<void> get arrivals => huawei.Push.onMessageReceivedStream;

  @override
  Stream<String> get taps async* {
    yield _rowOf(await huawei.Push.getInitialNotification());
    yield* huawei.Push.onNotificationOpenedApp.map(_rowOf);
  }

  static String _rowOf(Object? opened) => switch (opened) {
    {'extras': {'row': final String row}} => row,
    _ => '',
  };
}

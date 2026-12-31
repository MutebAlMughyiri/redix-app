// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../auth/session.dart';
import '../notifications/notification_row.dart';
import 'push_service.dart';

/// The bell's notifications on the phone while REDIX is closed (UC-036, redix-app #52): a push is the bell's notification delivered to its person's signed-in
/// phones, and tapping it does what its row does. A phone without a push service, or a build without its keys, gets none and the app goes on.
class Pushes {
  /// The pushes of whoever is signed in through [session], by the [services] this build has keys for: [onArrival] hears one that came while the app was open, [onTap] the
  /// row of one tapped, once signed in.
  Pushes(this.session, Iterable<PushService> services, {required this.onArrival, required this.onTap}) : _services = services.where((service) => service.isBuilt);

  /// Google's first: a phone without its services answers with an error, and Huawei's is asked then (D7).
  static const phoneServices = <PushService>[GooglePush(), HuaweiPush()];

  final Iterable<PushService> _services;

  /// The session the phone's token is kept on.
  final Session session;

  /// Hears a push that arrived while the app was open (R13).
  final VoidCallback onArrival;

  /// Opens what a tapped push is about (R3).
  final ValueChanged<NotificationRow> onTap;

  final _listening = <StreamSubscription<void>>[];
  var _service = '';
  var _token = '';
  var _language = '';
  var _tapped = '';

  /// Listens to what reaches this phone, and to the session, which the token is kept on and a tap waits for (R4).
  Future<void> start() async {
    for (final service in _services) {
      await service.start();
      _hear(service.tokens, (token) {
        _service = service.name;
        _token = token;
        unawaited(_keep());
      });
      _hear(service.arrivals, (_) => onArrival());
      _hear(service.taps, (row) {
        _tapped = row;
        _openTapped();
      });
    }
    session.access.addListener(_onAccess);
    _onAccess();
  }

  /// The pushes come in [language], the app's, from now on (R12).
  void speak(String language) {
    _language = language;
    unawaited(_keep());
  }

  /// Stops listening.
  void dispose() {
    session.access.removeListener(_onAccess);
    for (final heard in _listening) {
      unawaited(heard.cancel());
    }
  }

  void _hear<T>(Stream<T> stream, ValueChanged<T> onEach) => _listening.add(stream.listen(onEach, onError: (Object error) => debugPrint('Push not heard: $error')));

  void _onAccess() {
    _openTapped();
    if (session.isOpen) {
      unawaited(_token.isEmpty ? _register() : _keep());
    }
  }

  /// Opens the row tapped last, once someone is signed in (R4).
  void _openTapped() {
    if (session.isOpen && _tapped.isNotEmpty) {
      final row = NotificationRow.fromJson(jsonDecode(_tapped) as Map<String, dynamic>);
      _tapped = '';
      onTap(row);
    }
  }

  /// The first service this phone has is its own (D7); none, and they are asked again at the next sign-in or start.
  Future<void> _register() async {
    for (final service in _services) {
      try {
        return await service.register();
      } on Exception catch (error) {
        debugPrint('No push through ${service.name} on this phone: $error');
      }
    }
  }

  /// Keeps this phone's token on its session, its pushes in the app's language (R12): a change no screen shows, so no read waits for it and no screen reads again for it
  /// (redix-api #232).
  Future<void> _keep() async {
    if (!session.isOpen || _token.isEmpty || _language.isEmpty) {
      return;
    }
    try {
      await session.requests.putUncounted('/me/push', {'service': _service, 'token': _token}, _language);
    } on Exception catch (error) {
      debugPrint('The push token was not kept: $error');
    }
  }
}

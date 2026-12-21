// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:redix/push/push_service.dart';
import 'package:uuid/uuid.dart';

/// The push services of a phone without Google's, in place of the real ones, which no test reaches (redix-api #53 R18): Firebase answers with an error, and the second hands
/// the phone a token and each push the case makes. Off until a case turns it on, so no other class's phone is pushed.
class HandedPush implements PushService {
  const HandedPush._(this.name, {required this.isOnThePhone});

  /// Firebase, which the phone lacks, and Push Kit, which it has (D7).
  static const services = [HandedPush._('firebase', isOnThePhone: false), HandedPush._('huawei', isOnThePhone: true)];

  /// Whether the app is built with the services' keys.
  static var isOn = false;

  static final _tokens = StreamController<String>.broadcast();
  static final _arrivals = StreamController<void>.broadcast();
  static final _taps = StreamController<String>.broadcast();
  static var _opening = '';

  /// The service hands the phone a new token, as each does now and then.
  static void renew() => _tokens.add('stand-in-${const Uuid().v4()}');

  /// A push arrives while the app is open.
  static void arrive() => _arrivals.add(null);

  /// The person taps the push of the bell's [row].
  static void tap(Map<String, dynamic> row) => _taps.add(jsonEncode(row));

  /// The person taps the push of the bell's [row] while the app is closed, which opens it.
  static void opens(Map<String, dynamic> row) => _opening = jsonEncode(row);

  @override
  final String name;

  /// Whether the phone has this service.
  final bool isOnThePhone;

  @override
  bool get isBuilt => isOn;

  @override
  Future<void> start() async {}

  @override
  Future<void> register() async {
    if (!isOnThePhone) {
      throw PlatformException(code: 'SERVICE_NOT_AVAILABLE');
    }
    renew();
  }

  @override
  Stream<String> get tokens => isOnThePhone ? _tokens.stream : const Stream.empty();

  @override
  Stream<void> get arrivals => isOnThePhone ? _arrivals.stream : const Stream.empty();

  @override
  Stream<String> get taps async* {
    if (isOnThePhone) {
      yield _opening;
      _opening = '';
      yield* _taps.stream;
    }
  }
}

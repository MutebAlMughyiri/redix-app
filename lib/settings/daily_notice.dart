// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_object.dart';
import '../auth/session.dart';
import '../words/word_fill.dart';
import '../words/words.dart';

/// Whether the signed-in person is told of the day's withdrawals, and at what time of the day, HH:mm in each project's zone: one setting for all their projects
/// (redix-api #121 R5, D5).
class DailyNoticeSetting {
  /// The setting [isOn] at [at].
  const DailyNoticeSetting({required this.isOn, required this.at});

  /// The setting as the API answers it.
  DailyNoticeSetting.fromJson(Map<String, dynamic> json) : isOn = json['isOn'] as bool, at = json['at'] as String;

  /// Before the API answers: on at midnight, as it keeps everyone until they choose (D2).
  static const unread = DailyNoticeSetting(isOn: true, at: '00:00');

  /// True while the person is told.
  final bool isOn;

  /// The time they are told at, HH:mm.
  final String at;

  /// What the line under Shared settings' «تنبيه سحوبات اليوم» says: its time while on, Off when not.
  String lineIn(Words words) => isOn ? words.dailyNoticeLine.fill([at]) : words.dailyNoticeOff;
}

/// The person's day's notice setting, read as Shared settings opens, and kept by [keep] (UC-076 R6).
class DailyNotice extends ApiObject<DailyNoticeSetting> {
  /// The setting of [session]'s person.
  DailyNotice(Session session) : super(session, path, 'dailyNotice', _settingOf, DailyNoticeSetting.unread);

  /// The route that reads and keeps it.
  static const path = '/me/daily-notice';

  /// Keeps [setting], then reads it again; an empty string once kept, otherwise the word key of the refusal, `dailyNotice.invalidTime` among them.
  Future<String> keep(DailyNoticeSetting setting) => put(path, {'isOn': setting.isOn, 'at': setting.at});

  static DailyNoticeSetting _settingOf(Object? json) => DailyNoticeSetting.fromJson(json! as Map<String, dynamic>);
}

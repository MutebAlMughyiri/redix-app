// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';
import '../notifications/notification_kind.dart';
import '../words/word_fill.dart';
import '../words/words.dart';

/// Which of the bell's kinds also reach the signed-in person by email, and whether a code or Google ever proved their address (redix-api #124 R7, UC-077 R2).
class EmailChoicesSetting {
  /// The [kinds], each with whether it is mailed, in the order the API lists them, and whether the address [isProven].
  const EmailChoicesSetting({required this.isProven, required this.kinds});

  /// The setting as the API answers it.
  EmailChoicesSetting.fromJson(Map<String, dynamic> json)
    : isProven = json['isProven'] as bool,
      kinds = {for (final choice in json['kinds'] as List<dynamic>) NotificationKind.values.byName((choice as Map<String, dynamic>)['kind'] as String): choice['byEmail'] as bool};

  /// Before the API answers: no kind listed, so nothing is drawn as chosen.
  static const unread = EmailChoicesSetting(isProven: true, kinds: {});

  /// True once a code to the address or Google signed the person in, or they confirmed it in My email: until then only the welcome is mailed (UC-077 R4).
  final bool isProven;

  /// Each kind the bell tells, with whether it is mailed.
  final Map<NotificationKind, bool> kinds;

  /// What the line under Shared settings' «البريد الإلكتروني» says: how many kinds are mailed.
  String lineIn(Words words) => words.emailsLine.fill(['${kinds.values.where((byEmail) => byEmail).length}']);
}

/// The person's email choices, read as Shared settings opens, and kept by [keep] (UC-077 R2).
class EmailChoices extends ApiObject<EmailChoicesSetting> {
  /// The choices of [session]'s person.
  EmailChoices(Session session) : super(session, path, 'emails', _settingOf, EmailChoicesSetting.unread);

  /// The route that reads and keeps them.
  static const path = '/me/emails';

  /// Keeps [kinds], then reads them again; an empty string once kept, otherwise the word key of the refusal.
  Future<String> keep(Map<NotificationKind, bool> kinds) => put(path, {
    'kinds': [for (final choice in kinds.entries) {'kind': choice.key.name, 'byEmail': choice.value}],
  });

  static EmailChoicesSetting _settingOf(Object? json) => EmailChoicesSetting.fromJson(json! as Map<String, dynamic>);
}

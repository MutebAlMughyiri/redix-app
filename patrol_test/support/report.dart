// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/widgets.dart';

/// What one phone case did (redix-api #216), as Allure's open results format keeps it: its steps, the data each request made, and the phone's screen as it
/// ended. The PC keeps it in the run's folder, naming it and its picture where `{uuid}` stands, and redix-api-automation's ReportPage draws Extent's or Allure's
/// page from it.
class CaseRecord {
  CaseRecord(this.name, this.className) : _start = DateTime.now().millisecondsSinceEpoch;

  /// No case: what the support records into between cases, which nothing keeps.
  static final none = CaseRecord('', '');

  /// The case running now, which the steps and [Given]'s requests record into.
  static var current = none;

  final String name;
  final String className;
  final int _start;
  final _steps = <Map<String, Object>>[];

  /// A step done, called [action].
  void step(String action) => _steps.add({'name': action, 'status': 'passed'});

  /// A step done on the element keyed [key]: [action] and the key's name.
  void stepOn(String action, Key key) => step('$action ${'$key'.replaceAll(RegExp(r"[\[\]<>']"), '')}');

  /// A request [Given] sent, [line] being its method and path: the step, and the JSON sent and answered beside it, except a sign-in's, which holds a code or a
  /// token, and the report is shared (R8).
  void request(String line, int status, String sent, String answered) => _steps.add({
    'name': '$line → $status',
    'status': 'passed',
    if (!line.contains('/auth/')) 'parameters': [if (sent.isNotEmpty) {'name': 'sent', 'value': sent}, if (answered.isNotEmpty) {'name': 'answered', 'value': answered}],
  });

  /// The record as Allure keeps it, once the case ended [status], passed, failed, broken or skipped, because of [reason].
  Map<String, Object> result(String status, String reason) => {
    'uuid': '{uuid}',
    'name': name,
    'fullName': '$className.$name',
    'status': status,
    'statusDetails': {'message': reason},
    'start': _start,
    'stop': DateTime.now().millisecondsSinceEpoch,
    'labels': [
      {'name': 'suite', 'value': className},
    ],
    'steps': _steps,
    'attachments': [
      {'name': 'The phone as the case ended', 'source': '{uuid}-attachment.png', 'type': 'image/png'},
    ],
  };
}

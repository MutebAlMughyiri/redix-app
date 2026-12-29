// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/format/date_format.dart';
import 'package:redix/projects/project.dart';

void main() {
  test('a date shows as dd.MM.yyyy, with two digits for the day and the month', () {
    expect(formatDate(DateTime(2026, 3, 1)), '01.03.2026');
    expect(formatDate(DateTime(2026, 11, 25)), '25.11.2026');
  });

  test('findings row 418: a moment the API sends in UTC stays that moment, and a project reads it on its own clock, its day and hour, whatever the phone\'s', () {
    final moment = momentOf('2026-11-15T22:30:00Z');

    expect(moment.isAtSameMomentAs(DateTime.utc(2026, 11, 15, 22, 30)), isTrue);
    final riyadh = Project.fromJson({
      'id': 'project-0', 'name': 'مشروع A', 'startDate': '2026-11-01', 'status': 'active', 'rejectionReason': '', 'description': '', 'location': '', 'isInactive': false,
      'units': <Object>[], 'permissions': <Object>[], 'roleName': '', 'unseenTables': <Object>[], 'timeZone': 'Asia/Riyadh', 'capitalItemId': '', 'distributionsItemId': '', 'salesItemId': '', 'sells': false,
      'utcOffsetMinutes': 180,
    });
    expect(formatMoment(riyadh.clockOf(moment)), '16.11.2026 01:30');
  });

  test("the owner, 29 Dec 2026: with no project open, as from the project list, a moment reads on the phone's own clock", () {
    final moment = momentOf('2026-11-15T22:30:00Z');

    expect(formatMoment(Project.none().clockOf(moment)), formatMoment(moment.toLocal()));
  });
}

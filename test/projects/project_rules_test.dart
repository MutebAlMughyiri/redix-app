// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter_test/flutter_test.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/projects/project_rules.dart';

/// redix-api #107 R2: a project as the API's newProject and declaredPartners take it, passing what the API takes and refusing what it refuses, with its code.
void main() {
  setUp(() => config.apply({'nameMaxLength': '12', 'projectDescriptionMaxLength': '10'}));
  tearDown(() => config.apply({}));

  test('UC-004: a project named, described within its limit, with units of their own names and named partners passes', () {
    expect(refusalOfProject('مشروع A', 'فلل', ['A1', 'A2'], ['خالد']), '');
    expect(refusalOfProject(' مشروع A ', '', [], []), '');
  });

  test('UC-004: a name empty or past nameMaxLength, or a description past projectDescriptionMaxLength, is refused, the name first', () {
    expect(refusalOfProject('  ', '', [], []), 'invalidName');
    expect(refusalOfProject('مشروع الفلل الشرقية', '', [], []), 'invalidName');
    expect(refusalOfProject('مشروع A', 'ثلاث فلل في حي الياسمين', [], []), 'invalidDescription');
    expect(refusalOfProject('', 'ثلاث فلل في حي الياسمين', [], []), 'invalidName');
  });

  test('UC-006: two units of one name, once trimmed, are unitNameTaken; an unnamed unit is invalidName', () {
    expect(refusalOfProject('مشروع A', '', ['A1', ' A1 '], []), 'unitNameTaken');
    expect(refusalOfProject('مشروع A', '', ['A1', ' '], []), 'invalidName');
  });

  test("UC-004: of the name, the description and the units the last refusal found answers, as the API's newProject keeps the last", () {
    expect(refusalOfProject('', '', ['A1', 'A1'], []), 'unitNameTaken');
    expect(refusalOfProject('مشروع A', 'ثلاث فلل في حي الياسمين', ['A1', 'A1'], []), 'unitNameTaken');
  });

  test('redix-api #109: a partner the naming rule refuses is invalidName, once the project passes', () {
    expect(refusalOfProject('مشروع A', '', ['A1'], ['خالد', ' ']), 'invalidName');
  });
}

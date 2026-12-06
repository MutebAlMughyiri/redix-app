// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/structure/categories_screen.dart';

import '../support/given.dart';
import '../support/phone_case.dart';
import '../support/steps.dart';

/// What the line under the category [id] says.
String detailsOf(PatrolIntegrationTester $, String id) => $.tester.widget<Text>(find.byKey(CategoriesScreen.categoryDetailsKey(id))).data!;

void main() {
  phoneClass('Main categories (UC-012)', () {
    phoneCase('redix-api #196 R4: main categories show in order, each with how many items it holds', ($) async {
      final manager = await Given.manager();
      final first = await Given.category(manager, 'Category one ${Given.unique()}');
      final second = await Given.category(manager, 'Category two ${Given.unique()}');
      await Given.item(manager, first, 'أول');
      await Given.item(manager, first, 'ثان');
      await $.fromTheHome(manager, HomeScreen.categoriesKey(manager.projectId));
      await $.goTo($(CategoriesScreen.categoryNameKey(second)));
      await $.goTo($(CategoriesScreen.categoryNameKey(first)));
      expect(detailsOf($, first), contains('2'));
      expect($.topOf(CategoriesScreen.categoryNameKey(first)), lessThan($.topOf(CategoriesScreen.categoryNameKey(second))));
    });

    phoneCase('redix-app #126 R1, R2: Main categories change nothing: no New category, no handle, no menu, no swipe', ($) async {
      final manager = await Given.manager(project: 'مشروع B');
      await $.fromTheHome(manager, HomeScreen.categoriesKey(manager.projectId));
      await $.reach($(keyedBy(CategoriesScreen.categoryNameKey)));
      expectNothingToChange();
      await $.picture('categories');
    });
  });
}

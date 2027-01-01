// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/config/store.dart';
import 'package:redix/home/home_screen.dart';
import 'package:redix/settings/shared_settings_screen.dart';
import 'package:redix/update/update_screen.dart';

import '../support/given.dart';
import '../support/offline_steps.dart';
import '../support/pc.dart';
import '../support/phone_case.dart';
import '../support/phone_screens.dart';
import '../support/steps.dart';

/// A build above this one, which the cases require to put the app below the minimum.
final newerBuild = AppConfig.thisBuild + 1;

/// Has dev require [build], 0 for none, and reads the config again as the app does at start (redix-app #129 R2).
Future<void> requireBuild(int build) async {
  await Pc.keepSetting('appMinimumBuild', '$build');
  await config.refresh();
}

/// REDIX's page in each store as dev names it for the cases, each its own, so a case tells which one Update opens.
final storeLinks = {for (final store in Store.values) store: 'https://redix.test/${store.name}'};

/// A case of the update screen, on dev with every store's link set, as a raised minimum needs (redix-app #139 R4), which puts dev's minimum and links back
/// however it ends, so no later case opens on the update screen.
void updateCase(String name, Future<void> Function(PatrolIntegrationTester $) body) => phoneCase(name, ($) async {
  try {
    for (final MapEntry(key: store, value: link) in storeLinks.entries) {
      await Pc.keepSetting(store.key, link);
    }
    await body($);
  } finally {
    await Pc.restoreNetwork();
    await requireBuild(0);
    for (final store in Store.values) {
      await Pc.keepSetting(store.key, '');
    }
    await $.pumpAndSettle();
  }
});

void main() {
  phoneClass('Force update (redix-app #129)', () {
    updateCase('R1, D5: a build below the minimum opens only the update screen, which no route gets past and Back leaves', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await requireBuild(newerBuild);
      await $.says(UpdateScreen.titleKey, $.words.updateTitle);
      await $.says(UpdateScreen.whyKey, $.words.updateWhy);
      expect($(HomeScreen.titleKey), findsNothing);

      final router = GoRouter.of($.tester.element(find.byKey(UpdateScreen.titleKey)));
      router.go(SharedSettingsScreen.path);
      await $.pumpAndSettle();
      expect($(UpdateScreen.titleKey), findsOneWidget);
      expect(router.canPop(), isFalse, reason: 'Back on a screen nothing is under leaves the app');
    });

    updateCase('redix-app #139 R1, R2: Update opens, outside the app, REDIX\'s page in the store the phone updates from, Google Play on a phone no store installed it on', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await requireBuild(newerBuild);
      await $.reach($(UpdateScreen.updateKey));
      expect(await Store.ofThisPhone(), Store.googlePlay, reason: 'adb installed the app, which names no store');
      expect(config.linkTo(Store.googlePlay), storeLinks[Store.googlePlay]);
      expect($.isEnabled(UpdateScreen.updateKey), isTrue);
      await $.leavesTheAppBy(UpdateScreen.updateKey);
      await $.reach($(UpdateScreen.titleKey));
    });

    updateCase('redix-app #139 R2, R5: an iPhone updates from the App Store, an Android phone from AppGallery only when Huawei\'s store installed it, else from Google Play', ($) async {
      expect(Store.of(TargetPlatform.iOS, 'com.apple'), Store.appStore);
      expect(Store.of(TargetPlatform.iOS, 'com.apple.testflight'), Store.appStore);
      expect(Store.of(TargetPlatform.android, 'com.huawei.appmarket'), Store.appGallery);
      expect(Store.of(TargetPlatform.android, 'com.android.vending'), Store.googlePlay);
      expect(Store.of(TargetPlatform.android, ''), Store.googlePlay, reason: 'an app installed by hand names no installer');
      await requireBuild(newerBuild);
      expect({for (final store in Store.values) store: config.linkTo(store)}, storeLinks, reason: 'the app reads each store\'s link under its own key');
    });

    updateCase('R3: a minimum raised while the app is away shows the update screen as it comes back, and lowered again the app opens as before', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await $.platform.mobile.pressHome();
      await Pc.keepSetting('appMinimumBuild', '$newerBuild');
      await $.platform.mobile.openApp();
      // Waits without reach's swipe of the home: the update screen replaces the home mid-swipe once the config read on coming back answers.
      await $.says(UpdateScreen.titleKey, $.words.updateTitle);

      await $.platform.mobile.pressHome();
      await Pc.keepSetting('appMinimumBuild', '0');
      await $.platform.mobile.openApp();
      await $.gone($(UpdateScreen.titleKey));
    });

    updateCase('R5: offline, the minimum last read still holds, as the app reads its kept config at start', ($) async {
      final manager = await Given.manager();
      await $.onTheHome(manager);
      await requireBuild(newerBuild);
      await $.reach($(UpdateScreen.titleKey));
      await Pc.cutNetwork();
      await Pc.keepSetting('appMinimumBuild', '0');
      await config.refresh();
      await config.restore();
      await $.pumpAndSettle();
      expect($(UpdateScreen.titleKey), findsOneWidget);
    });

    updateCase('R6: an entry kept on the phone is not lost to the update screen, and reaches the server once the app opens again', ($) async {
      final made = await offlineProject();
      await readyOnTheHome($, made);
      await Pc.cutNetwork();
      await keepOnPhone($, made);
      await Pc.keepSetting('appMinimumBuild', '$newerBuild');
      await Pc.restoreNetwork();
      await config.refresh();
      await $.reach($(UpdateScreen.titleKey));
      await requireBuild(0);
      await $.gone($(UpdateScreen.titleKey));
      var sent = <String>[];
      for (var tries = 0; tries < 30 && sent.isEmpty; tries++) {
        await $.tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
        await $.pump();
        sent = await Given.waitingIds(made.manager);
      }
      expect(sent, hasLength(1));
    });

    updateCase('R7: a build at the minimum opens as today', ($) async {
      final manager = await Given.manager();
      await requireBuild(AppConfig.thisBuild);
      await $.onTheHome(manager);
      expect($(UpdateScreen.titleKey), findsNothing);
    });
  });
}

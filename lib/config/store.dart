// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// A store a phone updates REDIX from, whose REDIX page `GET /config` answers under its [key], the link the update screen opens (redix-app #139 R1).
enum Store {
  /// Apple's App Store, where every iPhone updates REDIX.
  appStore('Stores__AppStore'),

  /// Google Play, where an Android phone updates REDIX unless Huawei's store installed it.
  googlePlay('Stores__GooglePlay'),

  /// Huawei's AppGallery, where an Android phone Huawei's store installed REDIX on updates it.
  appGallery('Stores__AppGallery');

  const Store(this.key);

  /// The key `GET /config` answers this store's link under.
  final String key;

  /// The store a phone on [platform] updates REDIX from, [installer] naming what installed it: the App Store on an iPhone, AppGallery on an
  /// Android phone Huawei's store installed it on, Google Play on any other (redix-app #139 R2, R5).
  static Store of(TargetPlatform platform, String installer) => platform == TargetPlatform.iOS ? appStore : installer == 'com.huawei.appmarket' ? appGallery : googlePlay;

  /// The store this phone updates REDIX from, as [of] reads it, an app installed by hand naming no installer.
  static Future<Store> ofThisPhone() async => of(defaultTargetPlatform, (await PackageInfo.fromPlatform()).installerStore ?? '');
}

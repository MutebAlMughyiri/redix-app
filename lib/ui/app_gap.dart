// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// Every gap the app leaves between two things one under or beside the other, in one place, as `AppColor` holds every color (redix-api #230, the
/// review of 31 Dec 2026): a screen names how far apart two things stand, and this says how far that is. Changing a gap here changes it on every
/// screen that leaves it.
abstract final class AppGap {
  /// Between a thing and the few words that belong to it.
  static const double tiny = 4;

  /// Between two things that go together.
  static const double small = 8;

  /// Between two lines of one part.
  static const double medium = 12;

  /// Between two fields or two parts, the gap a screen leaves most.
  static const double large = 16;

  /// Before what closes a screen, a dialog's buttons or the line under its form.
  static const double larger = 24;

  /// The widest, before a screen's first field.
  static const double largest = 32;
}

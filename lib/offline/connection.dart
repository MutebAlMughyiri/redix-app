// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import '../words/word_getters.g.dart';

/// Whether the API answers, as the last request found, and the oldest copy shown since it stopped answering, which the line over every screen says (redix-app #93 R5,
/// R6, R11). Kept in memory only: a new start finds out again.
class Connection extends ChangeNotifier {
  static final _none = DateTime.fromMillisecondsSinceEpoch(0);

  var _isCut = false;
  var _oldestCopy = _none;

  /// Whether the last request got no answer at all.
  bool get isCut => _isCut;

  /// When the oldest copy shown since the API stopped answering was read; [hasShownACopy] says whether one was.
  DateTime get oldestCopy => _oldestCopy;

  /// Whether a copy answered for the API since it stopped answering.
  bool get hasShownACopy => _oldestCopy != _none;

  /// The word key said when the API answered but what it answered could not be read: a body that is not JSON, or one in a shape this version does not read.
  static const answerNotReadKey = WordKey.commonAnswerNotRead;

  /// The word key of why a call to the API failed: [unreached], the caller's word asking to check the network, while the last request got no answer at all, and
  /// [answerNotReadKey] once it answered, since then the network is not what failed (R10; the owner, 29 Dec 2026). The one place the two are told apart.
  String whyFailed(String unreached) => _isCut ? unreached : answerNotReadKey;

  /// The API answered, whatever it answered: a refusal or a server error is an answer too (R10).
  void answered() {
    if (_isCut || hasShownACopy) {
      _isCut = false;
      _oldestCopy = _none;
      notifyListeners();
    }
  }

  /// A request got no answer: refused by the network, unreachable or out of time.
  void cut() {
    if (!_isCut) {
      _isCut = true;
      notifyListeners();
    }
  }

  /// A copy read at [moment] answered for the API, so nothing on the screen is said to be fresher than the oldest of them (R11).
  void showedCopy(DateTime moment) {
    if (!hasShownACopy || moment.isBefore(_oldestCopy)) {
      _oldestCopy = moment;
      notifyListeners();
    }
  }
}

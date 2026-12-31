// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// Which contracts the screen shows, each knowing its word and which contracts it keeps.
enum ContractFilter {
  /// Every contract.
  all(WordKey.contractsFilterAll),

  /// Those overrun.
  overrun(WordKey.contractsFilterOverrun),

  /// Those with no value set yet.
  noValue(WordKey.contractsFilterNoValue);

  const ContractFilter(this.wordKey);

  /// The key of the word that names this filter.
  final String wordKey;
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// What kind of account holds a project's money (FR-22), as the API names it, each knowing its word.
enum AccountType {
  /// A bank account.
  bank(WordKey.accountsTypeBank, WordKey.accountsBanks),

  /// Cash held by one person.
  cashCustody(WordKey.accountsTypeCashCustody, WordKey.accountsCustodies);

  const AccountType(this.wordKey, this.groupWordKey);

  /// The key of the word that names this type.
  final String wordKey;

  /// The key of the word over the accounts of this type on Accounts (redix-app #89).
  final String groupWordKey;
}

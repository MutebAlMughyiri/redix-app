// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/word_getters.g.dart';

/// What a file is to the entry it is on, named as the API names it, with the word key that names it on the entry's page (redix-app #115, AC-49.10, D5).
enum EntryAttachmentRole {
  /// A purchase's invoice.
  invoice(WordKey.entriesFileInvoice),

  /// A contractor payment's receipt voucher.
  receipt(WordKey.entriesFileReceipt),

  /// Anything else: revenue's file, or one put on an entry whose table the project no longer offers.
  other(WordKey.entriesFileOther);

  const EntryAttachmentRole(this.wordKey);

  /// The key of the word that names it.
  final String wordKey;
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../attachments/invoice_capture.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../projects/project.dart';
import '../words/words.dart';
import 'entry_link_screen.dart';
import 'entry_row.dart';
import 'opened_entry.dart';
import '../format/parts_line.dart';

/// An entry as text for any app the phone shares to, ending in its link (redix-app #83): the one owner of that text and that link, for every kind.
abstract final class EntryShare {
  /// The link that opens [entry] of the project [projectId] in REDIX (R6).
  static String linkOf(String projectId, EntryRow entry) => 'https://$linkHost${EntryLinkScreen.pathOf(projectId, entry.id)}';

  /// [entry] of [project] as lines in the app's language, its money and date as the app shows them, then its link (R3, R4, R10). An entry its account does not cover
  /// says so, without the account's balance, since the message can travel outside the project (redix-app #89, R16).
  static String textOf(Project project, EntryRow entry, Words words) => [
    partsLine([words.text(entry.kind.wordKey), project.name]),
    labelled(words.entryShareItem, entry.title),
    if (entry.supplierName.isNotEmpty) labelled(words.entryShareSupplier, entry.supplierName),
    labelled(words.entryShareAmount, formatMoney(entry.amount)),
    labelled(words.entryShareDate, formatDate(entry.date)),
    labelled(words.entryShareStatus, words.text(entry.status.wordKey)),
    if (entry.accountName.isNotEmpty) labelled(words.entryShareAccount, entry.accountName),
    if (entry.accountShortBy > 0) words.entryShareAccountShort,
    if (entry.paymentMethodName.isNotEmpty) labelled(words.entrySharePaymentMethod, entry.paymentMethodName),
    labelled(words.entryShareAuthor, entry.authorName),
    if (entry.description.isNotEmpty) labelled(words.entryShareDescription, entry.description),
    linkOf(project.id, entry),
  ].join('\n');

  /// Hands [entry]'s text, and nothing else, to the phone's share sheet through [capture] (R2, R5).
  static Future<void> share(InvoiceCapture capture, Project project, EntryRow entry, Words words) => capture.shareText(textOf(project, entry, words));

  /// Reads the entry [entryId] through [opened], made for this share alone since the page that saved it has closed, shares it and disposes [opened]: what the message
  /// after saving offers (R1), whichever list the entry would show in (findings row 207). An entry that cannot be read shares nothing.
  static Future<void> shareSaved(InvoiceCapture capture, Project project, OpenedEntry opened, String entryId, Words words) async {
    await opened.open(entryId);
    if (!opened.value.isNone) {
      await share(capture, project, opened.value, words);
    }
    opened.dispose();
  }
}

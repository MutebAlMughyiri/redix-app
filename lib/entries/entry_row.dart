// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api.dart';
import '../auth/permission.dart';
import '../format/date_format.dart';
import '../projects/project.dart';
import '../words/word_getters.g.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'entry_kind.dart';
import 'entry_status.dart';

/// An entry on a list (UC-037).
class EntryRow {
  /// No entry: approved and nobody's, so nothing may be done to it; [isNone] says so.
  EntryRow.none()
    : id = '',
      number = 0,
      kind = EntryKind.purchase,
      status = EntryStatus.approved,
      rejectionReason = '',
      date = DateTime(1),
      enteredAt = DateTime(1),
      changeRefusal = 'entryApproved',
      describeRefusal = 'notYourEntry',
      removedWith = Permission.removeApprovedEntries,
      removeRefusal = '',
      amount = 0,
      title = '',
      supplierName = '',
      authorName = '',
      isMine = false,
      description = '',
      accountName = '',
      paymentMethodName = '',
      accountShortBy = 0;

  /// True for no entry: one its list does not hold.
  bool get isNone => id.isEmpty;

  /// An entry as the API answers it.
  EntryRow.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      number = json['number'] as int,
      kind = EntryKind.values.byName(json['kind'] as String),
      status = EntryStatus.values.byName(json['status'] as String),
      rejectionReason = json['rejectionReason'] as String,
      date = DateTime.parse(json['entryDate'] as String),
      enteredAt = momentOf(json['enteredAt'] as String),
      changeRefusal = json['changeRefusal'] as String,
      describeRefusal = json['describeRefusal'] as String,
      removedWith = Permission.values.byName(json['removedWith'] as String),
      removeRefusal = json['removeRefusal'] as String,
      amount = (json['amount'] as num).toDouble(),
      title = json['tableName'] as String,
      supplierName = json['supplierName'] as String,
      authorName = json['authorName'] as String,
      isMine = json['isMine'] as bool,
      description = json['description'] as String,
      accountName = json['accountName'] as String,
      paymentMethodName = json['paymentMethodName'] as String,
      accountShortBy = (json['accountShortBy'] as num).toDouble();

  /// The entry's id.
  final String id;

  /// «رقم القيد», its number in the project, given by the server when it first kept the entry (redix-api #128, FR-54); 0 for none.
  final int number;

  /// What it is.
  final EntryKind kind;

  /// Where it stands.
  final EntryStatus status;

  /// Why it was rejected, while it stands rejected; empty otherwise.
  final String rejectionReason;

  /// Its date.
  final DateTime date;

  /// «وقت الإدخال», the moment it was entered, in UTC: the entry's screen shows it on its project's clock (findings rows 416, 418).
  final DateTime enteredAt;

  /// The code the API would refuse the signed-in user's change of it with now, empty while they may change it: Edit's state and the reason under it when gray,
  /// as the API decides them (the owner, 24 Nov 2026, redix-api findings row 398).
  final String changeRefusal;

  /// Whether the signed-in user may change it now, as the API says.
  bool get mayChange => changeRefusal.isEmpty;

  /// The code the API would refuse the signed-in user's change of its description with beyond «وصف القيود» and a finished project, empty while they may (AC-50.2,
  /// redix-api #225 row 595).
  final String describeRefusal;

  /// The permission taking it away asks: removing approved entries for an approved one (redix-api #119), deleting entries for any other.
  final Permission removedWith;

  /// The code the API would refuse the signed-in user's taking it away with beyond [removedWith] and a finished project, empty while they may (redix-api #225 row 595).
  final String removeRefusal;

  /// What was paid.
  final double amount;

  /// What names it on every list: its table with its sheet in brackets, one name when they are called the same, as the API says it (redix-api #193, R38).
  final String title;

  /// Its supplier, or its contract's contractor.
  final String supplierName;

  /// Who entered it.
  final String authorName;

  /// True when the signed-in user entered it.
  final bool isMine;

  /// «الوصف», what it says; empty for nothing (redix-api #129).
  final String description;

  /// The account it was paid from or reached.
  final String accountName;

  /// How an expense was paid; empty when nobody said, and for any other entry.
  final String paymentMethodName;

  /// How much more it takes than its account holds; zero when its account covers it, or once decided (redix-app #89).
  final double accountShortBy;

  /// «قيد 312», what names it by its number (redix-api #128, AC-54.4), empty while it has none.
  String numberIn(Words words) => numberOf(number, words);

  /// «قيد 312», what names an entry by its [number] in [words] (redix-api #128, AC-54.4): the one owner of how an entry is called by it, on its card and in Approvals alike,
  /// empty for 0, none yet.
  static String numberOf(int number, Words words) => number > 0 ? words.entriesNumberOf.fill(['$number']) : '';

  /// True for a purchase or a contractor payment, which Add entry opens to change.
  bool get isExpense => kind.isExpense;

  /// True while it is not sent yet.
  bool get isDraft => status == EntryStatus.draft;

  /// Why the signed-in user may not change its description in [project] now, empty while they may, as the API decides it (AC-50.2).
  String descriptionRefusal(Project project, WordGetters words) => _refusalIn(project, Permission.describeEntries, describeRefusal, words);

  /// Why the signed-in user may not remove it from [project] now, empty while they may, as the API decides it (redix-api #119, #208 R6, R7).
  String removalRefusal(Project project, WordGetters words) => _refusalIn(project, removedWith, removeRefusal, words);

  /// Why the signed-in user may not change it now, empty while they may, in the API's words (UC-033).
  String changingRefusal(WordGetters words) => mayChange ? '' : words.text(refusalKeyOf(changeRefusal, 'expenses'));

  /// Why the signed-in user may not send it for approval from [project] now, empty while they may: the project finished or «إرسال القيود» missing, then why it may
  /// not change.
  String sendingRefusal(Project project, WordGetters words) => _refusalIn(project, Permission.sendEntries, changeRefusal, words);

  /// Why the signed-in user may not act on it with [permission] in [project]: the project finished or the permission missing, then [code], its own refusal the API
  /// sent, in its words; the web says the same (redix-api #225 row 595).
  String _refusalIn(Project project, Permission permission, String code, WordGetters words) {
    final lacking = project.refusal(permission, words);
    return lacking.isNotEmpty || code.isEmpty ? lacking : words.text(refusalKeyOf(code, 'expenses'));
  }

  /// Whether the signed-in user may bring it back into [project] once removed: an approved one, by its own permission (redix-api #208 R5).
  bool mayRestoreIn(Project project) => isApproved && project.may(Permission.restoreEntries);

  /// True while it waits for a decision.
  bool get isPending => status == EntryStatus.pendingApproval;

  /// True once approved.
  bool get isApproved => status == EntryStatus.approved;

  /// True when it was rejected.
  bool get isRejected => status == EntryStatus.rejected;
}

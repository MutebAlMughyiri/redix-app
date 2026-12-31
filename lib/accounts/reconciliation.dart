// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../words/word_getters.g.dart';

/// One account against the books.
class ReconciliationBalance {
  /// A balance as the API answers it.
  ReconciliationBalance.fromJson(Map<String, dynamic> json)
    : accountId = json['accountId'] as String,
      accountName = json['accountName'] as String,
      booksBalance = (json['booksBalance'] as num).toDouble(),
      actualBalance = (json['actualBalance'] as num).toDouble(),
      wasChecked = json['wasChecked'] as bool;

  /// The account.
  final String accountId;

  /// Its name.
  final String accountName;

  /// What the books say it holds now.
  final double booksBalance;

  /// What it really held at the latest check.
  final double actualBalance;

  /// True when the latest check held this account; an account added since was never checked (findings row 187).
  final bool wasChecked;
}

/// The accounts against the books (BR-08).
class ReconciliationFigures {
  /// The figures as the API answers them.
  ReconciliationFigures.fromJson(Map<String, dynamic> json)
    : at = momentOf(json['at'] as String),
      surplus = (json['surplus'] as num).toDouble(),
      actualTotal = (json['actualTotal'] as num).toDouble(),
      difference = (json['difference'] as num).toDouble(),
      unlistedBooks = (json['unlistedBooks'] as num).toDouble(),
      balances = [for (final row in json['balances'] as List<dynamic>) ReconciliationBalance.fromJson(row as Map<String, dynamic>)];

  /// Nothing yet.
  ReconciliationFigures.none() : at = DateTime(1), surplus = 0, actualTotal = 0, difference = 0, unlistedBooks = 0, balances = const [];

  /// When the latest check was done.
  final DateTime at;

  /// What the accounts should hold.
  final double surplus;

  /// What they really held at the latest check.
  final double actualTotal;

  /// That total less the surplus.
  final double difference;

  /// The books balance of the accounts [balances] leaves out, disabled and never counted.
  final double unlistedBooks;

  /// Each bank account and custody.
  final List<ReconciliationBalance> balances;

  /// What the accounts held by a count of each account in [counted] at its figure: every other account at its books balance, so it adds nothing to
  /// the difference (findings row 588), as the API works out a kept count; this is the preview of it as typed.
  double countedTotal(Map<String, double> counted) => balances.fold(unlistedBooks, (sum, row) => sum + (counted[row.accountId] ?? row.booksBalance));

  /// What a count holding [counted] differs from the surplus: its counted total less the surplus, the preview of the API's
  /// accounts.Reconciliation.DifferenceOf (findings row 605).
  double differenceOf(Map<String, double> counted) => countedTotal(counted) - surplus;

  /// True once a check was done.
  bool get wasChecked => at.year > 1;
}

/// A project's accounts against its books (UC-041), and the way to enter what they really hold.
class Reconciliations extends ApiObject<ReconciliationFigures> {
  /// The figures of the project [projectId], seen through [session].
  Reconciliations(Session session, this.projectId)
    : super(session, '/projects/$projectId/reconciliations/latest', 'reconciliations', (json) => ReconciliationFigures.fromJson(json! as Map<String, dynamic>), ReconciliationFigures.none());

  /// The project.
  final String projectId;

  /// Keeps what each account really holds, by account id, as [typed]. Returns an empty string once kept, otherwise the word key of the refusal; a figure that is no
  /// number or has more than two decimals is refused here first, as the API refuses it (FR-24, redix-api #107 R2).
  Future<String> enter(Map<String, String> typed) async {
    if (typed.values.any((figure) => !isMoney(figure))) {
      return WordKey.reconciliationsInvalidAmount;
    }
    return change('/projects/$projectId/reconciliations', {
      'balances': [for (final MapEntry(key: accountId, value: figure) in typed.entries) {'accountId': accountId, 'actualBalance': parseNumber(figure)}],
    });
  }
}

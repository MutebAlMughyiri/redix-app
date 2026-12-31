// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';
import '../format/date_format.dart';

/// An approved purchase or contract payment of the VAT statement, as the VAT refund page lists it (the owner, 28 Dec 2026, redix-app #113).
class VatExpense {
  /// An expense as the API answers it.
  VatExpense.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int,
      date = DateTime.parse(json['date'] as String),
      party = json['party'] as String,
      vatNumber = json['vatNumber'] as String,
      description = json['description'] as String,
      total = (json['total'] as num).toDouble();

  /// Its entry's number.
  final int number;

  /// Its date.
  final DateTime date;

  /// The company it was paid to.
  final String party;

  /// That company's VAT number.
  final String vatNumber;

  /// What it was for.
  final String description;

  /// Its invoice's total, VAT included.
  final double total;
}

/// The VAT statement of a period: its approved expenses, oldest first, how many they are, their total and how many have no file, as the API reckons them,
/// and the entry whose file is missing, which refuses the files' ZIP (the owner, 28 Dec 2026, redix-app #113).
class VatStatementFigures {
  /// None read yet.
  const VatStatementFigures.none() : expenses = const [], count = 0, total = 0, withoutFiles = 0, entryMissingAFile = 0;

  /// A statement as the API answers it.
  VatStatementFigures.fromJson(Map<String, dynamic> json)
    : expenses = [for (final expense in json['expenses'] as List<dynamic>) VatExpense.fromJson(expense as Map<String, dynamic>)],
      count = json['count'] as int,
      total = (json['total'] as num).toDouble(),
      withoutFiles = json['withoutFiles'] as int,
      entryMissingAFile = json['entryMissingAFile'] as int;

  /// The period's approved purchases and contract payments, oldest first.
  final List<VatExpense> expenses;

  /// How many they are.
  final int count;

  /// Their total.
  final double total;

  /// How many of them have no file.
  final int withoutFiles;

  /// The number of the first of them whose file is not kept, which refuses the files' ZIP; 0 while every file is.
  final int entryMissingAFile;
}

/// The VAT statement of a project, read for the period the VAT refund page shows (the owner, 28 Dec 2026, redix-app #113).
class VatStatement extends ApiObject<VatStatementFigures> {
  /// The statement of the project [projectId], seen through [session].
  VatStatement(Session session, this.projectId) : super(session, '', 'reports', _figuresOf, const VatStatementFigures.none());

  /// The project.
  final String projectId;

  /// Reads the statement from [from] to [to], both days included.
  Future<void> readPeriod(DateTime from, DateTime to) {
    pointAt(Uri(path: '/projects/$projectId/vat-statement', queryParameters: {'from': apiDate(from), 'to': apiDate(to)}).toString());
    return load();
  }

  static VatStatementFigures _figuresOf(Object? json) => VatStatementFigures.fromJson(json! as Map<String, dynamic>);
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../auth/session.dart';

/// What waits for approval, as three figures (findings row 147, redix-api #226 A10): expenses, which lower the surplus once approved, revenue, which raises it,
/// and the partners' equity, which raises it by a capital put in and lowers it by a distribution taken out.
class WaitingFigures {
  /// The figures as the API answers them.
  WaitingFigures.fromJson(Map<String, dynamic> json)
    : expensesCount = json['expensesCount'] as int,
      expensesAmount = (json['expensesAmount'] as num).toDouble(),
      revenueCount = json['revenueCount'] as int,
      revenueAmount = (json['revenueAmount'] as num).toDouble(),
      partnersCount = json['partnersCount'] as int,
      partnersAmount = (json['partnersAmount'] as num).toDouble();

  /// The figures an issued periodic report kept of what waited when it was issued, under the names its answer gives them (redix-api findings row 410).
  WaitingFigures.ofReport(Map<String, dynamic> json)
    : expensesCount = json['pendingCount'] as int,
      expensesAmount = (json['pendingAmount'] as num).toDouble(),
      revenueCount = json['pendingRevenueCount'] as int,
      revenueAmount = (json['pendingRevenueAmount'] as num).toDouble(),
      partnersCount = json['pendingPartnersCount'] as int,
      partnersAmount = (json['pendingPartnersAmount'] as num).toDouble();

  /// Nothing waits.
  const WaitingFigures.none() : expensesCount = 0, expensesAmount = 0, revenueCount = 0, revenueAmount = 0, partnersCount = 0, partnersAmount = 0;

  /// How many purchases and contractor payments wait.
  final int expensesCount;

  /// What they come to.
  final double expensesAmount;

  /// How many revenue entries wait.
  final int revenueCount;

  /// What they would add to revenue; one whose choice is marked (−) takes away.
  final double revenueAmount;

  /// How many partners' equity entries wait.
  final int partnersCount;

  /// What they would add to the surplus.
  final double partnersAmount;

  /// How many entries wait in all: what Approvals lists.
  int get count => expensesCount + revenueCount + partnersCount;
}

/// What waits for approval in a project, which the home's card says to whoever sees the approvals, with See summary or without it, as the web's home draws it
/// (redix-api findings row 638).
class Waiting extends ApiObject<WaitingFigures> {
  /// What waits in the project [projectId], seen through [session].
  Waiting(Session session, String projectId) : super(session, '/projects/$projectId/waiting', 'waiting', (json) => WaitingFigures.fromJson(json! as Map<String, dynamic>), const WaitingFigures.none());

  /// Read only while a card shows it, as the summary is (redix-app #122 R1, R7).
  @override
  bool get readsOnlyWhileShown => true;
}

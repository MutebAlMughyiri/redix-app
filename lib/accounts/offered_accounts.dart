// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import 'account.dart';

/// What the signed-in user's entry may be paid from (BRS open question 4), or revenue may come into: whoever reads the project reads them. The API decides, and
/// refuses anything else.
class OfferedAccounts extends ApiList<Account> {
  /// The accounts of the project [projectId] an expense may be paid from, seen through [session].
  OfferedAccounts(Session session, String projectId) : super(session, '/projects/$projectId/accounts/offered', 'accounts', Account.fromJson);

  /// The accounts of the project [projectId] revenue may come into, seen through [session] (redix-api findings row 637).
  OfferedAccounts.forRevenue(Session session, String projectId) : super(session, '/projects/$projectId/accounts/offered/revenue', 'accounts', Account.fromJson);

  /// The active accounts the signed-in user holds, which their home shows (AC-22.1), with or without See accounts (redix-api findings row 638).
  List<Account> get mine => all.where((account) => account.isMine && account.isActive).toList();
}

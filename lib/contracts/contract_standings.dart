// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_list.dart';
import '../auth/session.dart';
import 'contract.dart';

/// The contracts the signed-in user sees, each with what it paid and what remains and none of its documents: Add entry's figures, which whoever reads the project
/// reads, as the web's Add entry shows them (redix-api findings row 637).
class ContractStandings extends ApiList<Contract> {
  /// The contracts of the project [projectId] as Add entry figures them, seen through [session].
  ContractStandings(Session session, String projectId) : super(session, '/projects/$projectId/contracts/standing', 'contracts', Contract.fromJson);
}

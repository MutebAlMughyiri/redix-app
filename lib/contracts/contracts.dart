// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../config/app_config.dart';
import '../config/limit.dart';
import '../api/counts.dart';
import '../format/number_format.dart';
import '../api/paged_list.dart';
import '../words/word_getters.g.dart';
import 'contract.dart';

/// What can change on a contract, as typed: its [name], its table's, empty for its item's own, its [value], empty while none is set, its [unitPrice] and [quantity],
/// empty when not used, its [notes], and the ids of the [attachmentIds] it is to carry besides those it does (redix-api #197).
typedef ContractTerms = ({String name, String value, String unitPrice, String quantity, String notes, List<String> attachmentIds});

/// A project's contracts (UC-020), and the one way to change them. Each change returns an empty string once made, otherwise the word key of the refusal.
class Contracts extends PagedList<Contract> {
  /// The contracts of the project [projectId], seen through [session].
  Contracts(Session session, this.projectId)
    : counts = Counts(session, '/projects/$projectId/contracts/count', 'contracts'),
      super(session, '/projects/$projectId/contracts', 'contracts', Contract.fromJson, (contract) => contract.id);

  /// The project these contracts belong to.
  final String projectId;

  /// How many contracts there are, and how many each filter keeps, by the filter's name (redix-api #235 D7).
  final Counts counts;

  /// Reads the first page and the counts beside it, so a change counts again with the list.
  @override
  Future<void> load() async {
    await Future.wait([super.load(), counts.load()]);
  }

  Map<String, Object> _bodyOf(ContractTerms terms) => {
    'name': terms.name.trim(),
    'value': _optional(terms.value),
    'unitPrice': _optional(terms.unitPrice),
    'quantity': _optional(terms.quantity),
    'notes': terms.notes,
    if (terms.attachmentIds.isNotEmpty) 'attachmentIds': terms.attachmentIds,
  };

  /// Adds a contract for [itemId] on [terms]; an item still empty is left out, for the API to refuse by name (findings row 701).
  /// A name or notes longer than a contract keeps are refused here first (redix-api #107 R2).
  Future<String> add(String itemId, ContractTerms terms) async {
    final refusal = _refusalOf(terms);
    return refusal.isNotEmpty ? refusal : await change('/projects/$projectId/contracts', {if (itemId.isNotEmpty) 'itemId': itemId, ..._bodyOf(terms)});
  }

  /// Amends [contract] to [terms], for [itemId], its payments going with it (redix-api #200 D1).
  /// A name or notes longer than a contract keeps are refused here first (redix-api #107 R2).
  Future<String> amend(Contract contract, ContractTerms terms, String itemId) async {
    final refusal = _refusalOf(terms);
    return refusal.isNotEmpty ? refusal : await put('/projects/$projectId/contracts/${contract.id}', {'itemId': itemId, ..._bodyOf(terms)});
  }

  /// What stops [terms] as they stand, as the API's refusal answers it, in its order: a value, a unit price or a quantity below zero or with more than two decimals
  /// (UC-020, redix-api #197 R6), a name longer than the API's nameMaxLength, notes, once trimmed, longer than its contractNotesMaxLength (redix-api #197 R4); empty
  /// when nothing does.
  static String _refusalOf(ContractTerms terms) {
    if (!_isOptionalMoney(terms.value)) {
      return WordKey.contractsInvalidValue;
    }
    if (!_isOptionalMoney(terms.unitPrice)) {
      return WordKey.contractsInvalidUnitPrice;
    }
    if (!_isOptionalMoney(terms.quantity)) {
      return WordKey.contractsInvalidQuantity;
    }
    return config.isTooLong(terms.name, Limit.name)
        ? WordKey.contractsInvalidName
        : (config.isTooLong(terms.notes, Limit.contractNotes) ? WordKey.contractsInvalidNotes : '');
  }

  /// [typed] as the API keeps it, 0 for one left empty, which is none set (redix-api #197 R2).
  static double _optional(String typed) => typed.trim().isEmpty ? 0 : parseNumber(typed);

  /// Whether [typed], left empty for none, is an amount not below zero with at most two decimals, as a contract's unit price and quantity are kept.
  static bool _isOptionalMoney(String typed) => typed.trim().isEmpty || (isMoney(typed) && parseNumber(typed) >= 0);

  /// Disables [contract]; it stays in the reports.
  Future<String> disable(Contract contract) => change('/projects/$projectId/contracts/${contract.id}/disable', {});

  /// Brings the disabled [contract] back.
  Future<String> enable(Contract contract) => change('/projects/$projectId/contracts/${contract.id}/enable', {});
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../auth/session.dart';
import '../config/app_config.dart';
import '../config/limit.dart';
import '../format/number_format.dart';
import '../naming/naming.dart';
import '../api/paged_list.dart';
import '../users/person_rules.dart';
import '../words/word_getters.g.dart';
import 'supplier.dart';
import 'supplier_search.dart';

/// What a person fills in about a supplier: its [name], and its [vatNumber] and [mobile], each empty for none.
typedef SupplierFields = ({String name, String vatNumber, String mobile});

/// What adding a supplier came to: the word key of its refusal, empty once added, and the supplier it made, none when it made none (AC-44.1).
typedef SupplierAnswer = ({String refusal, Supplier added});

/// A project's supplier register (UC-017), and the one way to change it. Each change returns an empty string once made, otherwise the word key of the refusal.
class Suppliers extends PagedList<Supplier> {
  /// The register of the project [projectId], seen through [session].
  Suppliers(Session session, this.projectId) : toPick = SupplierSearch(session, projectId), super(session, '/projects/$projectId/suppliers', 'suppliers', Supplier.fromJson, (supplier) => supplier.id);

  /// The project this register belongs to.
  final String projectId;

  /// What an entry may pick from this register.
  final SupplierSearch toPick;

  Map<String, Object> _bodyOf(SupplierFields fields) => {
    'name': fields.name,
    'vatNumber': westernDigits(fields.vatNumber.trim()),
    if (fields.mobile.isNotEmpty) 'mobile': westernDigits(fields.mobile),
  };

  /// Adds a supplier with [fields], what the API would refuse refused here first ([_refusalOf]), and answers what it came to.
  Future<SupplierAnswer> add(SupplierFields fields) async {
    final refusal = _refusalOf(fields);
    if (refusal.isNotEmpty) {
      return (refusal: refusal, added: Supplier.none());
    }
    final answer = await changeAnswered('/projects/$projectId/suppliers', _bodyOf(fields));
    return (refusal: answer.refusal, added: answer.body.containsKey('id') ? Supplier.fromJson(answer.body) : Supplier.none());
  }

  /// Changes [supplier] to [fields], refused here first as [add] is.
  Future<String> edit(Supplier supplier, SupplierFields fields) async {
    final refusal = _refusalOf(fields);
    return refusal.isNotEmpty ? refusal : await put('/projects/$projectId/suppliers/${supplier.id}', _bodyOf(fields));
  }

  /// Why [fields] cannot be a supplier, as the API's refusalOf answers it, in its order (BR-16, redix-api #107 R2): a name the naming rule refuses; a VAT number, in
  /// Western digits once trimmed, of anything but digits or longer than the API's vatNumberMaxLength; a mobile [isAcceptableMobile] refuses. Empty when it may be one.
  static String _refusalOf(SupplierFields fields) {
    final vatNumber = westernDigits(fields.vatNumber.trim());
    if (!isNamed(fields.name)) {
      return WordKey.suppliersInvalidName;
    }
    if (!RegExp(r'^[0-9]*$').hasMatch(vatNumber) || config.isTooLong(vatNumber, Limit.vatNumber)) {
      return WordKey.suppliersInvalidVatNumber;
    }
    return isAcceptableMobile(fields.mobile) ? '' : WordKey.suppliersInvalidMobile;
  }

  /// Takes [supplier] out of entry; it stays in the reports.
  Future<String> disable(Supplier supplier) => change('/projects/$projectId/suppliers/${supplier.id}/disable', {});

  /// Brings the disabled [supplier] back into entry.
  Future<String> enable(Supplier supplier) => change('/projects/$projectId/suppliers/${supplier.id}/enable', {});
}

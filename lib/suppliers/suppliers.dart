// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../format/number_format.dart';
import '../naming.dart';
import '../users/person_rules.dart';
import 'supplier.dart';
import 'supplier_search.dart';

/// What a person fills in about a supplier: its [name], its [vatNumber] and [mobile], each empty for none, and the id of its default item, empty for none.
typedef SupplierFields = ({String name, String vatNumber, String mobile, String defaultItemId});

/// A project's supplier register (UC-017), and the one way to change it. Each change returns an empty string once made, otherwise the word key of the refusal.
class Suppliers extends ApiList<Supplier> {
  /// The register of the project [projectId], seen through [session].
  Suppliers(Session session, this.projectId) : search = SupplierSearch(session, projectId), super(session, '/projects/$projectId/suppliers', 'suppliers', Supplier.fromJson);

  /// The project this register belongs to.
  final String projectId;

  /// What an entry may pick from this register.
  final SupplierSearch search;

  /// The supplier the last add made; none when it made none.
  Supplier get added => lastAnswer.containsKey('id') ? Supplier.fromJson(lastAnswer) : Supplier.none();

  Map<String, Object> _bodyOf(SupplierFields fields) => {
    'name': fields.name,
    'vatNumber': westernDigits(fields.vatNumber.trim()),
    if (fields.mobile.isNotEmpty) 'mobile': westernDigits(fields.mobile),
    if (fields.defaultItemId.isNotEmpty) 'defaultItemId': fields.defaultItemId,
  };

  /// Adds a supplier with [fields], what the API would refuse refused here first ([_refusalOf]).
  Future<String> add(SupplierFields fields) async => _refusalOf(fields).isNotEmpty ? _refusalOf(fields) : await change('/projects/$projectId/suppliers', _bodyOf(fields));

  /// Changes [supplier] to [fields], refused here first as [add] is.
  Future<String> edit(Supplier supplier, SupplierFields fields) async =>
      _refusalOf(fields).isNotEmpty ? _refusalOf(fields) : await put('/projects/$projectId/suppliers/${supplier.id}', _bodyOf(fields));

  /// Why [fields] cannot be a supplier, as the API's refusalOf answers it, in its order (BR-16, redix-api #107 R2): a name the naming rule refuses; a VAT number, in
  /// Western digits once trimmed, of anything but digits or longer than the API's vatNumberMaxLength; a mobile [isAcceptableMobile] refuses. Empty when it may be one.
  static String _refusalOf(SupplierFields fields) {
    final vatNumber = westernDigits(fields.vatNumber.trim());
    if (!isNamed(fields.name)) {
      return 'suppliers.invalidName';
    }
    if (!RegExp(r'^[0-9]*$').hasMatch(vatNumber) || config.isTooLong(vatNumber, Limit.vatNumber)) {
      return 'suppliers.invalidVatNumber';
    }
    return isAcceptableMobile(fields.mobile) ? '' : 'suppliers.invalidMobile';
  }

  /// Takes [supplier] out of entry; it stays in the reports.
  Future<String> disable(Supplier supplier) => change('/projects/$projectId/suppliers/${supplier.id}/disable', {});

  /// Brings the disabled [supplier] back into entry.
  Future<String> enable(Supplier supplier) => change('/projects/$projectId/suppliers/${supplier.id}/enable', {});
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:redix/auth/permission.dart';
import 'package:redix/structure/category.dart';
import 'package:redix/structure/columns.dart';
import 'package:uuid/uuid.dart';

import 'pc.dart';
import 'project_tables.dart';

/// Someone a case signs in as, and the project they are in.
class Person {
  /// [email] signs in, and [id] is in the project [projectId] called [projectName].
  const Person({required this.id, required this.email, required this.displayName, required this.projectId, required this.projectName});

  /// Nobody: what a case passes when no one else is meant.
  static const none = Person(id: '', email: '', displayName: '', projectId: '', projectName: '');

  /// Their user id, known for whoever a manager added.
  final String id;

  /// What they sign in with, where their codes go.
  final String email;

  /// What they are called.
  final String displayName;

  /// The one project they are in.
  final String projectId;

  /// What that project is called.
  final String projectName;

  /// The address of their project in the API.
  String get project => '/projects/$projectId';

  /// Whether this is nobody.
  bool get isNone => email.isEmpty;
}

/// A contract a case made.
typedef MadeContract = ({String id, String itemId, String supplierId, String contractor});

/// What a case finds already in place, made through the real API so that only what the case is about goes through the screens.
class Given {
  Given._();

  static const _base = String.fromEnvironment('API_BASE_URL');
  static const _adminEmail = String.fromEnvironment('TEST_ADMIN_EMAIL');

  /// The install this side of a case signs in on, beside the phone's own.
  static const _install = 'patrol';

  /// How long a token is used before another code is asked for, within the fifteen minutes it works (NFR-09).
  static const _tokenAge = Duration(minutes: 10);

  /// The token each email last signed in with, and when, so a case asks a code once and not at each of its steps.
  static final _tokens = <String, ({String token, DateTime at})>{};
  static var _made = 0;

  /// A short text no other case of this run has, since emails must not repeat.
  static String unique() => '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}${_made++}';

  /// A mobile no other case of this run has, since no two accounts share one (redix-api #190 R17).
  static String mobile() => '05${'${(DateTime.now().millisecondsSinceEpoch + _made++) % 100000000}'.padLeft(8, '0')}';

  /// A VAT number no other case of this run has: fifteen digits, starting and ending with 3.
  static String vatNumber() {
    final digits = '${DateTime.now().millisecondsSinceEpoch}${_made++}'.padLeft(13, '0');
    return '3${digits.substring(digits.length - 13)}3';
  }

  static String get _today => DateTime.now().toIso8601String().substring(0, 10);

  /// The admin, who approves projects.
  static Future<Person> admin() async => Person(id: (await _signedIn(_adminEmail))['userId'] as String, email: _adminEmail, displayName: '', projectId: '', projectName: '');

  /// The manager of a new project still waiting for the admin: someone whose first code made their account, who then started it (redix-api #190 R15, R19). Whatever is left
  /// empty is made up.
  static Future<Person> registered({String project = '', String manager = '', String mobile = '', String description = '', List<String> units = const [], List<String> partners = const [], String startDate = ''}) async {
    final mark = unique();
    final email = 'manager-$mark@example.com';
    final projectName = project.isEmpty ? 'Project $mark' : project;
    final displayName = manager.isEmpty ? 'Manager $mark' : manager;
    final session = await _signedIn(email);
    final token = session['accessToken'] as String;
    await _put('/me', {'displayName': displayName, 'mobile': mobile}, token);
    final made = await _post('/projects', {'name': projectName, 'startDate': startDate.isEmpty ? _today : startDate, 'units': units, 'description': description, 'partners': partners}, token);
    return Person(id: session['userId'] as String, email: email, displayName: displayName, projectId: made['id'] as String, projectName: projectName);
  }

  /// The payment methods every new manager's project is given after its approval, which its entries pay with: a project starts with none (redix-api #193 R12).
  static const givenPaymentMethods = ['شبكة', 'تحويل', 'كاش'];

  /// The manager of a new approved project holding [projectTables] and [givenPaymentMethods].
  static Future<Person> manager({String project = '', String manager = '', String description = '', List<String> units = const [], List<String> partners = const [], String startDate = ''}) async {
    final person = await registered(project: project, manager: manager, description: description, units: units, partners: partners, startDate: startDate);
    await approved(person.projectId);
    final token = await _tokenOf(person);
    await _sendFile('${person.project}/project-file', 'tables.json', projectTables, token);
    for (final name in givenPaymentMethods) {
      await _post('${person.project}/payment-methods', {'name': name}, token);
    }
    return person;
  }

  /// A new person in the project of [manager], holding [permissions] beside seeing it.
  static Future<Person> member(Person manager, {List<Permission> permissions = const [], String name = '', String mobile = '', String roleName = '', List<String> unseenTables = const []}) async {
    final mark = unique();
    final email = 'member-$mark@example.com';
    final displayName = name.isEmpty ? 'Member $mark' : name;
    final user = await _post('${manager.project}/users', {
      'email': email,
      'displayName': displayName,
      'mobile': mobile,
      'permissions': [for (final permission in permissions) permission.name],
      'roleName': roleName,
      'unseenTableIds': unseenTables,
    }, await _tokenOf(manager));
    return Person(id: user['id'] as String, email: email, displayName: displayName, projectId: manager.projectId, projectName: manager.projectName);
  }

  /// [by] makes [person] inactive in [by]'s project, as «تعطيل» in Users does (redix-api #126 D1).
  static Future<void> disabled(Person person, {required Person by}) async {
    await _post('${by.project}/users/${person.id}/disable', {}, await _tokenOf(by));
  }

  /// What the person of [email] may do in the project of [by], as the API lists it.
  static Future<List<String>> permissionsOf(Person by, String email) async {
    final users = await _getList('${by.project}/users', await _tokenOf(by));
    final user = users.cast<Map<String, dynamic>>().singleWhere((user) => user['email'] == email);
    final project = (user['projects'] as List<dynamic>).cast<Map<String, dynamic>>().singleWhere((project) => project['projectId'] == by.projectId);
    return (project['permissions'] as List<dynamic>).cast<String>();
  }

  /// [person] asks, in their project, for [gives] and to give up [takes], for [reason] (redix-api #112); the request's id is answered.
  static Future<String> permissionRequested(Person person, {List<String> gives = const ['moveMoney'], List<String> takes = const [], String reason = 'أنقل المال'}) async =>
      (await _post('${person.project}/permission-requests', {'gives': gives, 'takes': takes, 'reason': reason}, await _tokenOf(person)))['id'] as String;

  /// The requests waiting in the project of [by], who manages its users.
  static Future<List<Map<String, dynamic>>> waitingPermissionRequests(Person by) async =>
      (await _getList('${by.project}/permission-requests', await _tokenOf(by))).cast<Map<String, dynamic>>();

  /// [by] writes [roleName] for [person] in the project of [by].
  static Future<void> roleName(Person person, String roleName, {required Person by}) async {
    await _put('${by.project}/users/${person.id}/role-name', {'roleName': roleName}, await _tokenOf(by));
  }

  /// The admin approves the project [projectId].
  static Future<void> approved(String projectId) async {
    await _post('/projects/$projectId/approve', {}, await _adminToken());
  }

  /// The admin rejects the project [projectId], saying [reason].
  static Future<void> rejected(String projectId, String reason) async {
    await _post('/projects/$projectId/reject', {'reason': reason}, await _adminToken());
  }

  /// The admin decides everything waiting, so a case starts with an empty list.
  static Future<void> nothingWaiting() async {
    final token = await _adminToken();
    for (final waiting in await _getList('/projects/registered', token)) {
      await _post('/projects/${waiting['id']}/reject', {'reason': 'Cleared for a test'}, token);
    }
  }

  /// What the admin sees of the waiting project called [projectName].
  static Future<Map<String, dynamic>> waiting(String projectName) async {
    final all = await _getList('/projects/registered', await _adminToken());
    return all.cast<Map<String, dynamic>>().singleWhere((project) => project['name'] == projectName);
  }

  /// [person] starts another project, which waits for the admin, and its id is answered.
  static Future<String> started(Person person) async {
    final made = await _post('/projects', {'name': 'Started ${unique()}', 'startDate': _today, 'units': <String>[]}, await _tokenOf(person));
    return made['id'] as String;
  }

  /// [by] adds [person] to the project of [by].
  static Future<void> joined(Person person, {required Person by, List<Permission> permissions = const []}) async {
    final token = await _tokenOf(by);
    await _post('${by.project}/users', {'email': person.email}, token);
    await ticked(person, permissions, by: by);
  }

  /// [by] ticks [permissions] for [person] in the project of [by]: a manager ticks for themselves a permission nobody holds until it is ticked, as removing approved entries (redix-api #119).
  static Future<void> ticked(Person person, List<Permission> permissions, {required Person by}) async {
    final token = await _tokenOf(by);
    for (final permission in permissions) {
      await _post('${by.project}/users/${person.id}/permissions/${permission.name}', {}, token);
    }
  }

  /// [by] takes [person] off the project.
  static Future<void> removed(Person person, {required Person by}) async {
    await _delete('${by.project}/users/${person.id}/permissions/readProject', await _tokenOf(by));
  }

  /// [person] makes their project the default.
  static Future<void> defaultProject(Person person) async {
    await _post('${person.project}/default', {}, await _tokenOf(person));
  }

  /// [manager] renames their project to [name].
  static Future<void> renamed(Person manager, String name) async {
    await _put(manager.project, {'name': name}, await _tokenOf(manager));
  }

  /// [manager] closes their project.
  static Future<void> closed(Person manager) async {
    await _post('${manager.project}/close', {}, await _tokenOf(manager));
  }

  /// [manager] adds the category [name], of the expenses unless it [isRevenue], and its id is answered.
  static Future<String> category(Person manager, String name, {bool isRevenue = false}) async {
    final made = await _post('${manager.project}/categories', {'name': name, 'isRevenue': isRevenue}, await _tokenOf(manager));
    return made['id'] as String;
  }

  /// [manager] adds the item [name] of [type] to the category [categoryId], or standing alone for an empty one, with the column sets of [projectTables] its type needs, and
  /// its id is answered.
  static Future<String> item(Person manager, String categoryId, String name, {String type = 'both'}) async {
    final isRevenue = ItemType.values.byName(type).isRevenue;
    final made = await _post('${manager.project}/items', {
      'name': name,
      'type': type,
      if (categoryId.isNotEmpty) 'categoryId': categoryId,
      'setId': await setNamed(manager, isRevenue ? revenueSet : purchasesSet),
      'contractsSetId': await setNamed(manager, paymentsSet),
    }, await _tokenOf(manager));
    return made['id'] as String;
  }

  /// [manager] adds the sub-table [name] to the item [itemId], and its id is answered.
  static Future<String> subgroup(Person manager, String itemId, String name) async {
    final token = await _tokenOf(manager);
    await _post('${manager.project}/items/$itemId/subgroups', {'name': name}, token);
    final tables = await _getList('${manager.project}/items/$itemId/tables', token);
    return tables.cast<Map<String, dynamic>>().singleWhere((table) => table['name'] == name)['id'] as String;
  }

  /// The address of the columns of the set the tables of the item [itemId] point at, or its contracts with [ofContracts].
  static Future<String> _columnsOf(Person person, String itemId, {bool ofContracts = false}) async {
    final items = _rowsUnder(await _get('${person.project}/categories', await _tokenOf(person)), 'items');
    final item = items.singleWhere((item) => item['id'] == itemId);
    return Columns.pathOf(person.projectId, item[ofContracts ? 'contractsSetId' : 'setId'] as String);
  }

  /// [manager] adds a text column [name] to the set the tables of the item [itemId] point at, or its contracts with [ofContracts].
  static Future<void> column(Person manager, String itemId, String name, {bool required = false, bool ofContracts = false}) async {
    await _post(await _columnsOf(manager, itemId, ofContracts: ofContracts), {'name': name, 'holds': 'text', 'isRequired': required, 'showInReports': false}, await _tokenOf(manager));
  }

  /// The key of the column named [column] of the tables of the item [itemId], and the id of its choice named [choice], as an entry's values hold them.
  static Future<({String key, String id})> choice(Person person, String itemId, String column, String choice) async {
    final row = (await columns(person, itemId)).singleWhere((row) => row['name'] == column);
    final chosen = (row['choices'] as List<dynamic>).cast<Map<String, dynamic>>().singleWhere((row) => row['name'] == choice);
    return (key: row['key'] as String, id: chosen['id'] as String);
  }

  /// «مرتجع» of «نوع القيد» of the item [itemId], which makes its purchase a credit note (redix-api #129).
  static Future<({String key, String id})> creditNote(Person person, String itemId) => choice(person, itemId, 'نوع القيد', 'مرتجع');

  /// «سحب مبلغ» of «نوع الحركة» of the project's capital, which takes a partner's money out, or «إضافة مبلغ», which puts it in (redix-api #129).
  static Future<({String key, String id})> movement(Person person, {required bool withdrawal}) async {
    final items = _rowsUnder(await _get('${person.project}/categories', await _tokenOf(person)), 'items');
    return choice(person, items.singleWhere((item) => item['type'] == 'capital')['id'] as String, 'نوع الحركة', withdrawal ? 'سحب مبلغ' : 'إضافة مبلغ');
  }

  /// [manager] adds the column set [name], and its id is answered.
  static Future<String> columnSet(Person manager, String name) async => (await _post('${manager.project}/column-sets', {'name': name}, await _tokenOf(manager)))['id'] as String;

  /// [manager] adds the list [name] with [choices], each giving no sign, and its id is answered.
  static Future<String> list(Person manager, String name, {List<String> choices = const []}) async {
    final token = await _tokenOf(manager);
    final id = (await _post('${manager.project}/lists', {'name': name}, token))['id'] as String;
    for (final choice in choices) {
      await _post('${manager.project}/lists/$id/choices', {'name': choice, 'sign': 'none'}, token);
    }
    return id;
  }

  /// [manager] disables the item [itemId].
  static Future<void> itemDisabled(Person manager, String itemId) async {
    await _post('${manager.project}/items/$itemId/disable', {}, await _tokenOf(manager));
  }

  /// The first category of the project of [manager] that holds an item, and that item.
  static Future<({String categoryId, String itemId})> aCategoryAndItem(Person manager) async {
    final categories = await _getList('${manager.project}/categories', await _tokenOf(manager));
    final category = categories.cast<Map<String, dynamic>>().firstWhere((category) => (category['items'] as List<dynamic>).isNotEmpty);
    return (categoryId: category['id'] as String, itemId: ((category['items'] as List<dynamic>).first as Map<String, dynamic>)['id'] as String);
  }

  /// The name of the category that [entry] files a purchase in, its item and its general table.
  static Future<({String category, String itemId, String itemName, String tableId})> firstPurchaseTable(Person person) async {
    final categories = (await _getList('${person.project}/entry-tables', await _tokenOf(person))).cast<Map<String, dynamic>>();
    for (final category in categories) {
      for (final item in (category['items'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final tables = (item['tables'] as List<dynamic>).cast<Map<String, dynamic>>().where((table) => table['kind'] == 'general');
        if (item['isRevenue'] == false && tables.isNotEmpty) {
          return (category: category['name'] as String, itemId: item['id'] as String, itemName: item['name'] as String, tableId: tables.first['id'] as String);
        }
      }
    }
    throw StateError('The project offers no table for a purchase');
  }

  /// [manager] adds an account, a bank one unless [custodian] holds it, and its id is answered.
  static Future<String> account(Person manager, {String name = '', Person custodian = Person.none}) async {
    final token = await _tokenOf(manager);
    final accountName = name.isEmpty ? 'Bank ${unique()}' : name;
    await _post('${manager.project}/accounts', {
      'name': accountName,
      'type': custodian.isNone ? 'bank' : 'cashCustody',
      if (!custodian.isNone) 'custodianId': custodian.id,
    }, token);
    final all = await _getList('${manager.project}/accounts', token);
    return all.cast<Map<String, dynamic>>().singleWhere((account) => account['name'] == accountName)['id'] as String;
  }

  /// [manager] puts [amount] into the account [accountId] with approved revenue: money enters an account only through entries and transfers (redix-app #89).
  static Future<void> funded(Person manager, String accountId, num amount) async => entriesApproved(manager, [await revenue(manager, amount: amount, accountId: accountId)]);

  /// [manager] moves [amount] from the account [from] to [to] (FR-23), counted at once in both.
  static Future<void> transferred(Person manager, String from, String to, num amount) async =>
      _post('${manager.project}/transfers', {'fromAccountId': from, 'toAccountId': to, 'amount': amount, 'date': DateTime.now().toIso8601String().substring(0, 10), 'notes': ''}, await _tokenOf(manager));

  /// [manager] disables the account [accountId].
  static Future<void> accountDisabled(Person manager, String accountId) async {
    await _post('${manager.project}/accounts/$accountId/disable', {}, await _tokenOf(manager));
  }

  /// [manager] enters what each account in [balances] really holds.
  static Future<void> reconciled(Person manager, Map<String, num> balances) async {
    await _post('${manager.project}/reconciliations', {
      'balances': [for (final balance in balances.entries) {'accountId': balance.key, 'actualBalance': balance.value}],
    }, await _tokenOf(manager));
  }

  /// The payment methods of the project of [manager], in order.
  static Future<List<Map<String, dynamic>>> paymentMethods(Person manager) async => (await _getList('${manager.project}/payment-methods', await _tokenOf(manager))).cast<Map<String, dynamic>>();

  /// [manager] disables the payment method [methodId].
  static Future<void> paymentMethodDisabled(Person manager, String methodId) async {
    await _post('${manager.project}/payment-methods/$methodId/disable', {}, await _tokenOf(manager));
  }

  /// [manager] adds a partner on the project's capital item, with [login] as their login if given, and their id is answered.
  static Future<String> partner(Person manager, String name, {Person login = Person.none}) async {
    final token = await _tokenOf(manager);
    await _post('${manager.project}/partners', {'name': name, if (!login.isNone) 'userId': login.id}, token);
    final all = await _getList('${manager.project}/partners', token);
    return all.cast<Map<String, dynamic>>().singleWhere((partner) => partner['name'] == name)['id'] as String;
  }

  /// [manager] unticks the table [tableId] for [person], who then no longer sees its entries, a partner's capital among them (redix-api #106, #184).
  static Future<void> tableUnticked(Person manager, Person person, String tableId) async {
    await _post('${manager.project}/users/${person.id}/tables', {'seen': false, 'tableIds': [tableId]}, await _tokenOf(manager));
  }

  /// The id of the category «الجداول» lists the table [tableId] under, as [person] reads them (redix-api #106).
  static Future<String> categoryOfTable(Person person, String tableId) async {
    final categories = (await _getList('${person.project}/tables', await _tokenOf(person))).cast<Map<String, dynamic>>();
    return categories
        .singleWhere((category) => (category['items'] as List<dynamic>).cast<Map<String, dynamic>>().any((item) => (item['tables'] as List<dynamic>).cast<Map<String, dynamic>>().any((table) => table['id'] == tableId)))['id']
        as String;
  }

  /// [by] adds a supplier, and its id is answered: approved when [by] keeps the settings, otherwise waiting for approval.
  static Future<String> supplier(Person by, {String name = '', String vatNumber = '', String defaultItemId = ''}) async {
    final made = await _post('${by.project}/suppliers', {'name': name.isEmpty ? 'Supplier ${unique()}' : name, 'vatNumber': vatNumber, if (defaultItemId.isNotEmpty) 'defaultItemId': defaultItemId}, await _tokenOf(by));
    return made['id'] as String;
  }

  /// [manager] disables the supplier [supplierId].
  static Future<void> supplierDisabled(Person manager, String supplierId) async {
    await _post('${manager.project}/suppliers/$supplierId/disable', {}, await _tokenOf(manager));
  }

  /// [manager] adds a contract with a new contractor, and what it made is answered.
  static Future<MadeContract> contract(Person manager, {num value = 1000, bool openValue = false, String contractor = ''}) async {
    final token = await _tokenOf(manager);
    final name = contractor.isEmpty ? 'Contractor ${unique()}' : contractor;
    final supplier = await _post('${manager.project}/suppliers', {'name': name}, token);
    final categories = await _getList('${manager.project}/categories', token);
    final items = categories.expand((category) => category['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final item = items.firstWhere((item) => item['type'] == 'contractorPayments' || item['type'] == 'both');
    await _post('${manager.project}/contracts', {'supplierId': supplier['id'] as String, 'itemId': item['id'] as String, 'value': value, 'isOpenValue': openValue}, token);
    final all = await _getList('${manager.project}/contracts', token);
    final made = all.cast<Map<String, dynamic>>().singleWhere((contract) => contract['supplierName'] == name);
    return (id: made['id'] as String, itemId: item['id'] as String, supplierId: supplier['id'] as String, contractor: name);
  }

  /// The ids of the documents the contract [contractId] of [manager]'s project carries, in the order they were kept.
  static Future<List<String>> contractDocumentIds(Person manager, String contractId) async {
    final all = (await _getList('${manager.project}/contracts', await _tokenOf(manager))).cast<Map<String, dynamic>>();
    return [for (final document in all.singleWhere((contract) => contract['id'] == contractId)['documents'] as List<dynamic>) (document as Map<String, dynamic>)['id'] as String];
  }

  /// [manager] disables the contract [contractId].
  static Future<void> contractDisabled(Person manager, String contractId) async {
    await _post('${manager.project}/contracts/$contractId/disable', {}, await _tokenOf(manager));
  }

  /// [manager] keeps a small document, and its id is answered.
  static Future<String> document(Person manager, {String name = '', String group = ''}) async {
    final made = await _sendFile('${manager.project}/documents', 'document.txt', 'A test document ${unique()}.', await _tokenOf(manager), fields: {
      'name': name.isEmpty ? 'Document ${unique()}' : name,
      'group': group,
    });
    return made['id'] as String;
  }

  /// A purchase by [by] on the first general table a purchase can go to, sent for approval or, when [sent] is false, kept as a draft; a credit note when [creditNote], its
  /// «نوع القيد» «مرتجع». Its id is answered.
  static Future<String> entry(Person by, {bool sent = true, num amount = 100, String accountId = '', String supplierId = '', String notes = '', String itemId = '', String tableId = '', String date = '', bool creditNote = false}) async {
    final token = await _tokenOf(by);
    final table = await firstPurchaseTable(by);
    final note = creditNote ? await Given.creditNote(by, table.itemId) : (key: '', id: '');
    return _record(by, token, {
      'itemId': itemId.isEmpty ? table.itemId : itemId,
      'tableId': tableId.isEmpty ? table.tableId : tableId,
      'amount': amount,
      'accountId': accountId.isEmpty ? await account(by) : accountId,
      'paymentMethodId': await _firstIdOf('${by.project}/payment-methods', token),
      'supplierId': supplierId.isEmpty ? await _firstIdOf('${by.project}/suppliers', token) : supplierId,
      'submit': sent,
      'description': notes,
      if (date.isNotEmpty) 'date': date,
      if (creditNote) 'columnValues': {note.key: note.id},
    });
  }

  /// A payment by [manager] on [contract], sent for approval unless [sent] is false. Its id is answered.
  static Future<String> contractorPayment(Person manager, MadeContract contract, {bool sent = true, num amount = 100, String accountId = '', bool outside = false, String notes = ''}) async {
    final token = await _tokenOf(manager);
    return _record(manager, token, {
      'itemId': contract.itemId,
      'tableId': contract.id,
      'amount': amount,
      'accountId': accountId.isEmpty ? await account(manager) : accountId,
      'paymentMethodId': await _firstIdOf('${manager.project}/payment-methods', token),
      'submit': sent,
      'isOutsideContract': outside,
      'description': notes,
    });
  }

  /// Revenue by [manager] on the first revenue item with a table of its own, sent for approval unless [sent] is false. Its id is answered.
  static Future<String> revenue(Person manager, {bool sent = true, num amount = 300, String accountId = ''}) async {
    final token = await _tokenOf(manager);
    final categories = await _getList('${manager.project}/entry-tables', token);
    final items = categories.expand((category) => category['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final item = items.firstWhere((item) => item['isRevenue'] == true && (item['tables'] as List<dynamic>).any((table) => table['kind'] != 'partner'));
    final table = (item['tables'] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere((table) => table['kind'] != 'partner');
    return _record(manager, token, {'itemId': item['id'] as String, 'tableId': table['id'] as String, 'amount': amount, 'accountId': accountId.isEmpty ? await account(manager) : accountId, 'submit': sent});
  }

  /// Money the partner [partnerId] put in, or took out with [withdrawal], as «نوع الحركة» says (redix-api #129), entered by [manager]. Its id is answered.
  static Future<String> partnerMoney(Person manager, String partnerId, {bool sent = true, num amount = 500, bool withdrawal = false, String accountId = ''}) async {
    final token = await _tokenOf(manager);
    final categories = await _getList('${manager.project}/entry-tables', token);
    final items = categories.expand((category) => category['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final item = items.firstWhere((item) => (item['tables'] as List<dynamic>).any((table) => table['id'] == partnerId));
    final movement = await Given.movement(manager, withdrawal: withdrawal);
    return _record(manager, token, {'itemId': item['id'] as String, 'tableId': partnerId, 'amount': amount, 'accountId': accountId.isEmpty ? await account(manager) : accountId, 'columnValues': {movement.key: movement.id}, 'submit': sent});
  }

  /// [person] deletes the entry [entryId], which was never approved.
  static Future<void> entryDeleted(Person person, String entryId) async {
    await _delete('${person.project}/entries/$entryId', await _tokenOf(person));
  }

  /// [manager] approves the entries [entryIds].
  static Future<void> entriesApproved(Person manager, List<String> entryIds) async {
    await _post('${manager.project}/entries/approve', {'entryIds': entryIds}, await _tokenOf(manager));
  }

  /// [manager] rejects the entry [entryId], saying [reason].
  static Future<void> entryRejected(Person manager, String entryId, {String reason = 'المبلغ غير صحيح'}) async {
    await _post('${manager.project}/entries/$entryId/reject', {'reason': reason}, await _tokenOf(manager));
  }

  /// [manager] removes the approved entry [entryId] softly (redix-api #119), ticking the removal for themselves first, since nobody holds it until it is ticked.
  static Future<void> entryRemoved(Person manager, String entryId) async {
    await ticked(manager, [Permission.removeApprovedEntries], by: manager);
    await _delete('${manager.project}/entries/$entryId', await _tokenOf(manager));
  }

  /// [manager] issues the next periodic report.
  static Future<void> reportIssued(Person manager) async {
    await _post('${manager.project}/periodic-reports', {}, await _tokenOf(manager));
  }

  /// The ids of what waits for a decision in the project of [manager].
  static Future<List<String>> waitingIds(Person manager) async {
    final waiting = await _getList('${manager.project}/entries/pending', await _tokenOf(manager));
    return [for (final entry in waiting) (entry as Map<String, dynamic>)['id'] as String];
  }

  /// The entries of the project of [person], as the API lists them.
  static Future<List<Map<String, dynamic>>> entries(Person person) async => (await _getList('${person.project}/entries', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// The archive of the project of [manager], as the API hands it (UC-073): a case retrieves it on the phone.
  static Future<List<int>> archiveOf(Person manager) async {
    final answer = await http.get(Uri.parse('$_base${manager.project}/archive/json'), headers: {'Authorization': 'Bearer ${await _tokenOf(manager)}'});
    if (answer.statusCode != 200) {
      throw StateError('GET archive answered ${answer.statusCode}: ${answer.body}');
    }
    return answer.bodyBytes;
  }

  /// The «رقم القيد» the API gave the entry [entryId] of the project of [person] (redix-api #128): a case learns it here and finds it on the phone.
  static Future<int> numberOf(Person person, String entryId) async => (await entries(person)).singleWhere((row) => row['id'] == entryId)['number'] as int;

  /// The newest lines of the History at [path] of the project of [person], such as `accounts/history`, as the API answers them to [person]: a case learns a line's id
  /// here and finds it on the phone by its key.
  static Future<List<Map<String, dynamic>>> history(Person person, String path) async => (await _getList('${person.project}/$path', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// The lines of [person]'s own login, newest first, as «سجلي» reads them (redix-api #86).
  static Future<List<Map<String, dynamic>>> myHistory(Person person) async => (await _getList('/me/history', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// What [person] was told, newest first, as the API lists it.
  static Future<List<Map<String, dynamic>>> notifications(Person person) async => (await _getList('/notifications', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// The columns of the tables of the item [itemId], or of its contracts with [ofContracts].
  static Future<List<Map<String, dynamic>>> columns(Person manager, String itemId, {bool ofContracts = false}) async =>
      (await _getList(await _columnsOf(manager, itemId, ofContracts: ofContracts), await _tokenOf(manager))).cast<Map<String, dynamic>>();

  /// [manager] deletes the column [columnId] of the tables of the item [itemId].
  static Future<void> columnDeleted(Person manager, String itemId, String columnId) async {
    await _delete('${await _columnsOf(manager, itemId)}/$columnId', await _tokenOf(manager));
  }

  /// [manager] sends the draft [entryId] for approval.
  static Future<void> submitted(Person manager, String entryId) async {
    await _post('${manager.project}/entries/$entryId/submit', {}, await _tokenOf(manager));
  }

  /// The name of the category holding the item [itemId].
  static Future<String> categoryOf(Person manager, String itemId) async {
    final categories = (await _getList('${manager.project}/categories', await _tokenOf(manager))).cast<Map<String, dynamic>>();
    return categories.firstWhere((category) => (category['items'] as List<dynamic>).any((item) => item['id'] == itemId))['name'] as String;
  }

  /// The id of the category named [name] in the project of [manager].
  static Future<String> categoryNamed(Person manager, String name) => idNamed(manager, '${manager.project}/categories', name);

  // The ids of what a case named, each list's from its own route (findings row 236): a case learns an id from the API, never from the screen.

  /// The id of the account named [name] in [person]'s project.
  static Future<String> accountNamed(Person person, String name) => idNamed(person, '${person.project}/accounts', name);

  /// The id of the contract with the contractor named [contractor] in [person]'s project.
  static Future<String> contractWith(Person person, String contractor) => idNamed(person, '${person.project}/contracts', contractor, field: 'supplierName');

  /// The id of the document named [name] in [person]'s project.
  static Future<String> documentNamed(Person person, String name) => idNamed(person, '${person.project}/documents', name);

  /// The id of the table named [name] that Add entry offers [person], as its table picker lists it.
  static Future<String> entryTableNamed(Person person, String name) => idNamed(person, '${person.project}/entry-tables', name, inList: 'tables');

  /// The id of the entry of [amount] [person] sees in their project.
  static Future<String> entryOf(Person person, num amount) => idNamed(person, '${person.project}/entries', '$amount', field: 'amount');

  /// The id of the item named [name] in [person]'s project, in whichever category.
  static Future<String> itemNamed(Person person, String name) => idNamed(person, '${person.project}/categories', name, inList: 'items');

  /// The id of the supplier named [name] in [person]'s project.
  static Future<String> supplierNamed(Person person, String name) => idNamed(person, '${person.project}/suppliers', name);

  /// The id of the partner named [name] in [person]'s project.
  static Future<String> partnerNamed(Person person, String name) => idNamed(person, '${person.project}/partners', name);

  /// The id of the unit named [name] in [person]'s project.
  static Future<String> unitNamed(Person person, String name) => idNamed(person, '/projects', name, inList: 'units');

  /// The id of the project named [name] on [person]'s list of projects.
  static Future<String> projectNamed(Person person, String name) => idNamed(person, '/projects', name);

  /// The id of the payment method named [name] in [person]'s project.
  static Future<String> paymentMethodNamed(Person person, String name) => idNamed(person, '${person.project}/payment-methods', name);

  /// The id of the column set named [name] of [person]'s project.
  static Future<String> setNamed(Person person, String name) => idNamed(person, '${person.project}/column-sets', name);

  /// The id of the column named [name] of the set [setId].
  static Future<String> columnNamed(Person person, String setId, String name) => idNamed(person, Columns.pathOf(person.projectId, setId), name);

  /// The id of the list named [name] of [person]'s project.
  static Future<String> listNamed(Person person, String name) => idNamed(person, '${person.project}/lists', name);

  /// The id of the choice named [name] of the list [listId] of [person]'s project.
  static Future<String> choiceNamed(Person person, String listId, String name) async {
    final lists = (await _getList('${person.project}/lists', await _tokenOf(person))).cast<Map<String, dynamic>>();
    final choices = (lists.singleWhere((list) => list['id'] == listId)['choices'] as List<dynamic>).cast<Map<String, dynamic>>();
    return choices.singleWhere((choice) => choice['name'] == name)['id'] as String;
  }

  /// The id of the table named [name] of the item [itemId].
  static Future<String> tableNamed(Person person, String itemId, String name) => idNamed(person, '${person.project}/items/$itemId/tables', name);

  /// The id of the person called [displayName] in [person]'s project.
  static Future<String> userNamed(Person person, String displayName) => idNamed(person, '${person.project}/users', displayName, field: 'displayName');

  static Future<String> _record(Person by, String token, Map<String, Object> body) async {
    final id = const Uuid().v7();
    await _post('${by.project}/entries', {'id': id, 'date': _today, ...body}, token);
    return id;
  }

  static Future<String> _firstIdOf(String path, String token) async => ((await _getList(path, token)).first as Map<String, dynamic>)['id'] as String;

  static Future<String> _tokenOf(Person person) => _tokenFor(person.email);

  /// The token of [email], the last one while it works.
  static Future<String> _tokenFor(String email) async {
    final kept = _tokens[email];
    return kept != null && DateTime.now().difference(kept.at) < _tokenAge ? kept.token : (await _signedIn(email))['accessToken'] as String;
  }

  static Future<String> _adminToken() => _tokenFor(_adminEmail);

  /// Signs [email] in with the code mailed to it, as the app does, making its account if none holds it (redix-api #190 R19).
  static Future<Map<String, dynamic>> _signedIn(String email) async {
    await _post('/auth/email-code', {'login': email, 'install': _install});
    final session = await _post('/auth/email-code/finish', {'login': email, 'install': _install, 'code': await Pc.codeFor(email)});
    _tokens[email] = (token: session['accessToken'] as String, at: DateTime.now());
    return session;
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, Object> body, [String token = '']) async {
    final answer = await http.post(Uri.parse('$_base$path'), headers: {'Content-Type': 'application/json', if (token.isNotEmpty) 'Authorization': 'Bearer $token'}, body: jsonEncode(body));
    return _bodyOf('POST $path', answer);
  }

  /// Sends [content] as the file [fileName] to [path], with [fields] beside it.
  static Future<Map<String, dynamic>> _sendFile(String path, String fileName, String content, String token, {Map<String, String> fields = const {}}) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_base$path'))
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromString('file', content, filename: fileName));
    return _bodyOf('POST $path', await http.Response.fromStream(await request.send()));
  }

  static Future<void> _put(String path, Map<String, Object> body, String token) async {
    final answer = await http.put(Uri.parse('$_base$path'), headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'}, body: jsonEncode(body));
    _bodyOf('PUT $path', answer);
  }

  static Future<void> _delete(String path, String token) async => _bodyOf('DELETE $path', await http.delete(Uri.parse('$_base$path'), headers: {'Authorization': 'Bearer $token'}));

  static Future<List<dynamic>> _getList(String path, String token) async => await _get(path, token) as List<dynamic>;

  static Future<Object?> _get(String path, String token) async {
    final answer = await http.get(Uri.parse('$_base$path'), headers: {'Authorization': 'Bearer $token'});
    if (answer.statusCode != 200) {
      throw StateError('GET $path answered ${answer.statusCode}: ${answer.body}');
    }
    return jsonDecode(utf8.decode(answer.bodyBytes));
  }

  /// The id of the one row named [name] in what the API answers at [path] for [person] (findings row 236): a case learns the id of what it made from the API, never from the
  /// screen. [inList] names the lists its rows sit in, such as each category's `items`; empty for a list the API answers whole. [field] is what names a row, compared as a
  /// number when the API holds one there. Fails unless exactly one row is named so.
  static Future<String> idNamed(Person person, String path, String name, {String inList = '', String field = 'name'}) async {
    final answer = await _get(path, await _tokenOf(person));
    bool named(Map<String, dynamic> row) => row[field] is num ? row[field] == num.tryParse(name) : '${row[field]}' == name;
    final rows = (inList.isEmpty ? (answer! as List<dynamic>).whereType<Map<String, dynamic>>() : _rowsUnder(answer, inList)).where(named).toList();
    if (rows.length != 1) {
      throw StateError('GET $path holds ${rows.length} rows whose $field is $name');
    }
    return rows.single['id'] as String;
  }

  /// Every row of every list held under the name [inList] anywhere in [json].
  static Iterable<Map<String, dynamic>> _rowsUnder(Object? json, String inList) sync* {
    if (json is List<dynamic>) {
      for (final element in json) {
        yield* _rowsUnder(element, inList);
      }
    } else if (json is Map<String, dynamic>) {
      for (final entry in json.entries) {
        if (entry.key == inList && entry.value is List<dynamic>) {
          yield* (entry.value as List<dynamic>).whereType<Map<String, dynamic>>();
        }
        yield* _rowsUnder(entry.value, inList);
      }
    }
  }

  static Map<String, dynamic> _bodyOf(String what, http.Response answer) {
    if (answer.statusCode >= 300) {
      throw StateError('$what answered ${answer.statusCode}: ${answer.body}');
    }
    return answer.body.isEmpty ? {} : jsonDecode(utf8.decode(answer.bodyBytes)) as Map<String, dynamic>;
  }
}

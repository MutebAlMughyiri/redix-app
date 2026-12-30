// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:redix/auth/permission.dart';
import 'package:redix/config/app_config.dart';
import 'package:redix/entries/movement_type.dart';
import 'package:uuid/uuid.dart';

import 'pc.dart';
import 'project_tables.dart';
import 'report.dart';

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
typedef MadeContract = ({String id, String itemId, String name});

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
  static Future<Person> registered({String project = '', String manager = '', String mobile = '', String description = '', List<String> units = const [], String startDate = ''}) async {
    final mark = unique();
    final email = 'manager-$mark@example.com';
    final projectName = project.isEmpty ? 'Project $mark' : project;
    final displayName = manager.isEmpty ? 'Manager $mark' : manager;
    final session = await _signedIn(email);
    final token = session['accessToken'] as String;
    await _put('/me', {'displayName': displayName, 'mobile': mobile}, token);
    final made = await _post('/projects', {'name': projectName, 'startDate': startDate.isEmpty ? _today : startDate, 'units': units, 'description': description}, token);
    return Person(id: session['userId'] as String, email: email, displayName: displayName, projectId: made['id'] as String, projectName: projectName);
  }

  /// The payment methods every new manager's project is given after its approval, which its entries pay with: a project starts with none (redix-api #193 R12).
  static const givenPaymentMethods = ['شبكة', 'تحويل', 'كاش'];

  /// The manager of a new approved project holding [projectTables] and [givenPaymentMethods].
  static Future<Person> manager({String project = '', String manager = '', String description = '', List<String> units = const [], String startDate = ''}) async {
    final person = await registered(project: project, manager: manager, description: description, units: units, startDate: startDate);
    await approved(person.projectId);
    final token = await _tokenOf(person);
    await _sendFile('${person.project}/project-file', 'tables.json', projectTables, token);
    for (final name in givenPaymentMethods) {
      await _post('${person.project}/payment-methods', {'name': name}, token);
    }
    return person;
  }

  /// A new person in the project of [manager], holding [permissions] beside seeing it and the seven every member holds, ticked as the app's form ticks them
  /// (redix-api #208 R5); when [bare], [permissions] alone, none of the seven (#208 R4).
  static Future<Person> member(Person manager, {List<Permission> permissions = const [], String name = '', String mobile = '', String roleName = '', List<String> unseenTables = const [], bool bare = false}) async {
    final mark = unique();
    final email = 'member-$mark@example.com';
    final displayName = name.isEmpty ? 'Member $mark' : name;
    final user = await _post('${manager.project}/users', {
      'email': email,
      'displayName': displayName,
      'mobile': mobile,
      'permissions': [for (final permission in {if (!bare) ...await _everyMember(), ...permissions}) permission.name],
      'roleName': roleName,
      'unseenTableIds': unseenTables,
    }, await _tokenOf(manager));
    return Person(id: user['id'] as String, email: email, displayName: displayName, projectId: manager.projectId, projectName: manager.projectName);
  }

  /// Someone whose first code made their account, named and with a mobile, in no project yet (redix-api #190 R19): one who asks to join a project
  /// by its UUID (redix-api #202).
  static Future<Person> newcomer() async {
    final mark = unique();
    final email = 'newcomer-$mark@example.com';
    final displayName = 'Newcomer $mark';
    final session = await _signedIn(email);
    await _put('/me', {'displayName': displayName, 'mobile': mobile()}, session['accessToken'] as String);
    return Person(id: session['userId'] as String, email: email, displayName: displayName, projectId: '', projectName: '');
  }

  /// [person] asks to join the project of [manager] by its UUID (redix-api #202 R1); the request's id is answered.
  static Future<String> askedToJoin(Person person, Person manager) async =>
      (await _post('/join-requests', {'projectId': manager.projectId}, await _tokenOf(person)))['id'] as String;

  /// [person] takes their join request [request] back (redix-api #202 D4).
  static Future<void> joinWithdrawn(Person person, String request) async => _delete('/join-requests/$request', await _tokenOf(person));

  /// [by] lets the person of the join request [request] in, holding what every member holds (redix-api #202 D2).
  static Future<void> joinApproved(String request, {required Person by}) async {
    await _post('${by.project}/join-requests/$request/approve', {
      'roleName': '',
      'permissions': [for (final permission in await _everyMember()) permission.name],
      'unseenTableIds': <String>[],
    }, await _tokenOf(by));
  }

  /// The join requests of [person], waiting or rejected, newest first (redix-api #202 D4).
  static Future<List<Map<String, dynamic>>> joinRequestsOf(Person person) async => (await _getList('/join-requests/mine', await _tokenOf(person))).cast<Map<String, dynamic>>();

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
  static Future<String> permissionRequested(Person person, {List<String> gives = const ['transferMoney'], List<String> takes = const [], String reason = 'أنقل المال'}) async =>
      (await _post('${person.project}/permission-requests', {'gives': gives, 'takes': takes, 'reason': reason}, await _tokenOf(person)))['id'] as String;

  /// [by] gives the person of the permission request [request] what they asked for (redix-api #112).
  static Future<void> permissionsGiven(String request, {required Person by}) async {
    await _post('${by.project}/permission-requests/$request/approve', {}, await _tokenOf(by));
  }

  /// The requests waiting in the project of [by], who sees its permission requests.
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
    await _post('${by.project}/users', {'email': person.email, 'permissions': [for (final permission in await _everyMember()) permission.name]}, token);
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

  /// [person] keeps [number] as their number of rows somewhere other than this phone, as the web does (redix-api #235 R9).
  static Future<void> numberOfRows(Person person, int number) async {
    await _put('/me/number-of-rows', {'numberOfRows': number}, await _tokenOf(person));
  }

  /// [manager] renames their project to [name].
  static Future<void> renamed(Person manager, String name) async {
    await _put(manager.project, {'name': name}, await _tokenOf(manager));
  }

  /// [manager] keeps [link] as their project's location (redix-api #194).
  static Future<void> located(Person manager, String link) async {
    await _put('${manager.project}/location', {'location': link}, await _tokenOf(manager));
  }

  /// [manager] turns «تفعيل البيع» on, so their project's home shows «البيع والربح» (redix-api #229 D4).
  static Future<void> sells(Person manager) async {
    await _put('${manager.project}/sales', {'sells': true}, await _tokenOf(manager));
  }

  /// [manager] closes their project.
  static Future<void> closed(Person manager) async {
    await _post('${manager.project}/close', {}, await _tokenOf(manager));
  }

  /// [manager] adds the category [name], of the expenses unless it [isRevenue], and its id is answered.
  static Future<String> category(Person manager, String name, {bool isRevenue = false}) async {
    final made = await _post('${manager.project}/categories', {'name': name, 'side': isRevenue ? 'revenue' : 'expenses'}, await _tokenOf(manager));
    return made['id'] as String;
  }

  /// [manager] adds the item [name] of the expenses, or of the revenue, to the category [categoryId], or standing alone for an empty one, with one table named as it ticking
  /// the project's [columns] or its side's of [projectTables], and its id is answered.
  static Future<String> item(Person manager, String categoryId, String name, {bool isRevenue = false, List<String> columns = const []}) async {
    final made = await _post('${manager.project}/items', {
      'name': name,
      'side': isRevenue ? 'revenue' : 'expenses',
      if (categoryId.isNotEmpty) 'categoryId': categoryId,
      'tables': [
        {'name': '', 'columns': await _ticksOf(manager, columns.isNotEmpty ? columns : isRevenue ? revenueColumns : purchaseColumns)},
      ],
    }, await _tokenOf(manager));
    return made['id'] as String;
  }

  /// [manager] adds the table [name] to the item [itemId], ticking what its first table ticks, and its id is answered.
  static Future<String> table(Person manager, String itemId, String name) async {
    final tables = await _tablesOf(manager, itemId);
    await _post('${manager.project}/items/$itemId/tables', {'name': name, 'columns': tables.first['columns']}, await _tokenOf(manager));
    return tableNamed(manager, itemId, name);
  }

  /// The tables of the item [itemId], in their order, each with the columns it ticks.
  static Future<List<Map<String, dynamic>>> _tablesOf(Person person, String itemId) async =>
      (await _getList('${person.project}/items/$itemId/tables', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// The project's columns of [person]'s project, in their one order (redix-api #196 D3).
  static Future<List<Map<String, dynamic>>> columns(Person person) async => (await _getList('${person.project}/columns', await _tokenOf(person))).cast<Map<String, dynamic>>();

  /// [manager] puts the project's columns in the order of [ids], each named once, as «الأعمدة» drags them (redix-api #196 D3).
  static Future<void> columnsOrdered(Person manager, List<String> ids) async {
    await _post('${manager.project}/columns/reorder', {'ids': ids}, await _tokenOf(manager));
  }

  /// The project's column named [name].
  static Future<Map<String, dynamic>> columnNamed(Person person, String name) async => (await columns(person)).singleWhere((column) => column['name'] == name);

  /// The project's columns named [names] as a table ticks them, none required beyond what the API requires itself.
  static Future<List<Map<String, Object>>> _ticksOf(Person person, List<String> names) async => [
    for (final column in await columns(person))
      if (names.contains(column['name'])) {'columnId': column['id'] as String, 'isRequired': false},
  ];

  /// [manager] adds a column [name] holding [holds], a text unless said, with [choices] when it is a list, to the project, which no table ticks yet,
  /// and it is answered.
  static Future<Map<String, dynamic>> column(Person manager, String name, {String holds = 'text', List<String> choices = const []}) async {
    await _post('${manager.project}/columns', {'name': name, 'holds': holds, 'showInReports': false, if (choices.isNotEmpty) 'choices': choices}, await _tokenOf(manager));
    return columnNamed(manager, name);
  }

  /// [manager] adds the choice [name] to the list column [columnId], in a request of its own.
  static Future<void> choice(Person manager, String columnId, String name) async {
    await _post('${manager.project}/columns/$columnId/choices', {'name': name}, await _tokenOf(manager));
  }

  /// [manager] has the table [tableId] of the item [itemId], not a contract's, tick the column [columnId] too, [required] or not, in place of the column
  /// [instead] when named: a table takes one column that turns the amount below zero (findings row 517).
  static Future<void> columnTicked(Person manager, String itemId, String tableId, String columnId, {bool required = false, String instead = ''}) async {
    final table = (await _tablesOf(manager, itemId)).singleWhere((table) => table['id'] == tableId);
    await _put('${manager.project}/items/$itemId/tables/$tableId', {
      'name': table['name'],
      'columns': [...(table['columns'] as List<dynamic>).where((tick) => tick['columnId'] != instead), {'columnId': columnId, 'isRequired': required}],
    }, await _tokenOf(manager));
  }

  /// [manager] removes the project's column [columnId] from every table (redix-api #196 G3).
  static Future<void> columnRemoved(Person manager, String columnId) async {
    await _delete('${manager.project}/columns/$columnId', await _tokenOf(manager));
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

  /// The name of the category that [entry] files a purchase in, its item and its first table.
  static Future<({String category, String itemId, String itemName, String tableId})> firstPurchaseTable(Person person) async {
    final categories = (await _getList('${person.project}/entry-tables', await _tokenOf(person))).cast<Map<String, dynamic>>();
    for (final category in categories) {
      for (final item in (category['items'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final tables = (item['tables'] as List<dynamic>).cast<Map<String, dynamic>>().where((table) => table['kind'] == 'table');
        if (item['side'] == 'expenses' && tables.isNotEmpty) {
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

  /// [manager] adds a partner's table [name] to رأس المال, built into every project (redix-api #226), ticking a revenue table's columns, and the table's id is answered.
  static Future<String> capitalTable(Person manager, String name) async {
    final capital = await itemNamed(manager, 'رأس المال');
    await _post('${manager.project}/items/$capital/tables', {'name': name, 'columns': await _ticksOf(manager, revenueColumns)}, await _tokenOf(manager));
    return tableNamed(manager, capital, name);
  }

  /// [manager] adds the partner's table [name] to توزيعات الأرباح for their table [capitalTableId] in رأس المال (redix-api #226 D2), and its id is answered.
  static Future<String> distributionTable(Person manager, String name, String capitalTableId) async {
    final distributions = await itemNamed(manager, 'توزيعات الأرباح');
    await _post('${manager.project}/items/$distributions/tables', {'name': name, 'columns': await _ticksOf(manager, revenueColumns), 'capitalTableId': capitalTableId}, await _tokenOf(manager));
    return tableNamed(manager, distributions, name);
  }

  /// [manager] unticks the table [tableId] for [person], who then no longer sees its entries (redix-api #106).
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

  /// [by] adds a supplier, and its id is answered: approved when [by] holds approveSuppliers, otherwise waiting for approval.
  static Future<String> supplier(Person by, {String name = '', String vatNumber = ''}) async {
    final made = await _post('${by.project}/suppliers', {'name': name.isEmpty ? 'Supplier ${unique()}' : name, 'vatNumber': vatNumber}, await _tokenOf(by));
    return made['id'] as String;
  }

  /// [manager] disables the supplier [supplierId].
  static Future<void> supplierDisabled(Person manager, String supplierId) async {
    await _post('${manager.project}/suppliers/$supplierId/disable', {}, await _tokenOf(manager));
  }

  /// [manager] adds a contract named [name], a new one when empty, of [value], 0 for none set yet (redix-api #197 R2): a table of the first item of the expenses
  /// ticking a contract's columns of [projectTables] and the project's [columns]. What it made is answered.
  static Future<MadeContract> contract(Person manager, {num value = 1000, String name = '', List<String> columns = const []}) async {
    final token = await _tokenOf(manager);
    final contractName = name.isEmpty ? 'Contract ${unique()}' : name;
    final categories = await _getList('${manager.project}/categories', token);
    final items = categories.expand((category) => category['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final item = items.firstWhere((item) => item['side'] == 'expenses');
    await _post('${manager.project}/items/${item['id']}/tables', {
      'name': contractName,
      'isContract': true,
      'value': value,
      'columns': await _ticksOf(manager, [...contractColumns, ...columns]),
    }, token);
    final all = await _getList('${manager.project}/contracts', token);
    final made = all.cast<Map<String, dynamic>>().singleWhere((contract) => contract['name'] == contractName);
    return (id: made['id'] as String, itemId: item['id'] as String, name: contractName);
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

  /// A purchase by [by] on the first table a purchase can go to, sent for approval or, when [sent] is false, kept as a draft; a credit note when [creditNote], its
  /// money taken out (redix-api findings row 517 R3); keeping [columnValues] under their columns' keys (redix-api #211 R1); [movement] «بدون» for a table that asks no
  /// «نوع الحركة» (findings row 517). Its id is answered.
  static Future<String> entry(Person by, {bool sent = true, num amount = 100, String accountId = '', String supplierId = '', String notes = '', String itemId = '', String tableId = '', String date = '', bool creditNote = false, Map<String, String> columnValues = const {}, MovementType movement = MovementType.plus}) async {
    final token = await _tokenOf(by);
    final table = await firstPurchaseTable(by);
    return _record(by, token, {
      'itemId': itemId.isEmpty ? table.itemId : itemId,
      'tableId': tableId.isEmpty ? table.tableId : tableId,
      'amount': amount,
      'accountId': accountId.isEmpty ? await account(by) : accountId,
      'paymentMethodId': await _firstIdOf('${by.project}/payment-methods', token),
      'supplierId': supplierId.isEmpty ? await _firstIdOf('${by.project}/suppliers', token) : supplierId,
      'submit': sent,
      'description': creditNote && notes.isEmpty ? 'مرتجع' : notes,
      if (date.isNotEmpty) 'date': date,
      if (creditNote) 'movement': 'minus',
      if (columnValues.isNotEmpty) 'columnValues': columnValues,
    }, movement: movement);
  }

  /// A payment by [manager] on [contract], sent for approval unless [sent] is false, or a deduction from it when [deduction] is true (redix-api findings row 517 R3). Its id is
  /// answered.
  static Future<String> contractorPayment(Person manager, MadeContract contract, {bool sent = true, num amount = 100, String accountId = '', bool outside = false, String notes = '', bool deduction = false}) async {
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
      if (deduction) 'movement': 'minus',
    });
  }

  /// Revenue by [manager] on the first revenue item, sent for approval unless [sent] is false. Its id is answered.
  static Future<String> revenue(Person manager, {bool sent = true, num amount = 300, String accountId = ''}) async {
    final token = await _tokenOf(manager);
    final categories = await _getList('${manager.project}/entry-tables', token);
    final items = categories.expand((category) => category['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final item = items.firstWhere((item) => item['side'] == 'revenue' && (item['tables'] as List<dynamic>).isNotEmpty);
    final table = (item['tables'] as List<dynamic>).first as Map<String, dynamic>;
    return _record(manager, token, {'itemId': item['id'] as String, 'tableId': table['id'] as String, 'amount': amount, 'accountId': accountId.isEmpty ? await account(manager) : accountId, 'submit': sent});
  }

  /// Money put into the table [tableId] of رأس المال, or taken out of it with [withdrawal], entered by [manager]. Its id is answered.
  static Future<String> capitalMoney(Person manager, String tableId, {bool sent = true, num amount = 500, bool withdrawal = false, String accountId = ''}) async {
    final token = await _tokenOf(manager);
    return _record(manager, token, {'itemId': await itemNamed(manager, 'رأس المال'), 'tableId': tableId, 'amount': amount, 'accountId': accountId.isEmpty ? await account(manager) : accountId, if (withdrawal) 'movement': 'minus', 'submit': sent});
  }

  /// What the partner whose table in توزيعات الأرباح is [tableId] took out, [amount], of the account [accountId], entered by [manager] and sent for approval. Its id is answered.
  static Future<String> distributionMoney(Person manager, String tableId, String accountId, {num amount = 500}) async {
    final token = await _tokenOf(manager);
    return _record(manager, token, {'itemId': await itemNamed(manager, 'توزيعات الأرباح'), 'tableId': tableId, 'amount': amount, 'accountId': accountId, 'movement': 'minus', 'submit': true});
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

  /// The entry [entryId] as the API answers whoever opens it, with its attachments, which the list leaves out.
  static Future<Map<String, dynamic>> openedEntry(Person person, String entryId) async => await _get('${person.project}/entries/$entryId', await _tokenOf(person)) as Map<String, dynamic>;

  /// The archive of the project of [manager], as the API hands it (UC-073): a case retrieves it on the phone.
  static Future<List<int>> archiveOf(Person manager) async {
    final answer = await http.get(Uri.parse('$_base${manager.project}/archive/json'), headers: {'Authorization': 'Bearer ${await _tokenOf(manager)}'});
    if (answer.statusCode != 200) {
      throw StateError('GET archive answered ${answer.statusCode}: ${answer.body}');
    }
    return answer.bodyBytes;
  }

  /// The tables of the project of [manager] as a project workbook, as Export tables hands it (redix-api #199): a case imports it on the phone.
  static Future<List<int>> workbookOf(Person manager) async {
    final answer = await http.get(Uri.parse('$_base${manager.project}/project-file/xlsx'), headers: {'Authorization': 'Bearer ${await _tokenOf(manager)}'});
    if (answer.statusCode != 200) {
      throw StateError('GET project-file/xlsx answered ${answer.statusCode}: ${answer.body}');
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

  /// [person]'s email choices, as the API keeps them (redix-api #124).
  static Future<Map<String, dynamic>> emailChoices(Person person) async => await _get('/me/emails', await _tokenOf(person)) as Map<String, dynamic>;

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

  /// The id of the contract named [name] in [person]'s project.
  static Future<String> contractWith(Person person, String name) => idNamed(person, '${person.project}/contracts', name, field: 'name');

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

  /// The id of the unit named [name] in [person]'s project.
  static Future<String> unitNamed(Person person, String name) => idNamed(person, '/projects', name, inList: 'units');

  /// The id of the project named [name] on [person]'s list of projects.
  static Future<String> projectNamed(Person person, String name) => idNamed(person, '/projects', name);

  /// The id of the payment method named [name] in [person]'s project.
  static Future<String> paymentMethodNamed(Person person, String name) => idNamed(person, '${person.project}/payment-methods', name);

  /// The id of the table named [name] of the item [itemId].
  static Future<String> tableNamed(Person person, String itemId, String name) => idNamed(person, '${person.project}/items/$itemId/tables', name);

  /// The id of the person called [displayName] in [person]'s project.
  static Future<String> userNamed(Person person, String displayName) => idNamed(person, '${person.project}/users', displayName, field: 'displayName');

  /// Records [body] as an entry by [by], money added unless [movement] or the body says otherwise, or naming no movement at «بدون».
  static Future<String> _record(Person by, String token, Map<String, Object> body, {MovementType movement = MovementType.plus}) async {
    final id = const Uuid().v7();
    await _post('${by.project}/entries', {'id': id, 'date': _today, if (movement != MovementType.none) 'movement': movement.name, ...body}, token);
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
    await _post('/auth/sign-in-code', {'login': email, 'install': _install});
    final session = await _post('/auth/sign-in-code/finish', {'login': email, 'install': _install, 'code': await Pc.codeFor(email)});
    _tokens[email] = (token: session['accessToken'] as String, at: DateTime.now());
    return session;
  }

  /// The permissions every member holds, as the API's config answers them, the list the app's form ticks (redix-api #208 R5, findings row 645).
  static Future<List<Permission>> _everyMember() async {
    if (config.everyMember.isEmpty) {
      await config.refresh();
    }
    return config.everyMember;
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, Object> body, [String token = '']) async {
    final sent = jsonEncode(body);
    final answer = await http.post(Uri.parse('$_base$path'), headers: {'Content-Type': 'application/json', if (token.isNotEmpty) 'Authorization': 'Bearer $token'}, body: sent);
    return _bodyOf('POST $path', answer, sent: sent);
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
    final sent = jsonEncode(body);
    final answer = await http.put(Uri.parse('$_base$path'), headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'}, body: sent);
    _bodyOf('PUT $path', answer, sent: sent);
  }

  static Future<void> _delete(String path, String token) async => _bodyOf('DELETE $path', await http.delete(Uri.parse('$_base$path'), headers: {'Authorization': 'Bearer $token'}));

  static Future<List<dynamic>> _getList(String path, String token) async => await _get(path, token) as List<dynamic>;

  static Future<Object?> _get(String path, String token) async {
    final answer = await http.get(Uri.parse('$_base$path'), headers: {'Authorization': 'Bearer $token'});
    CaseRecord.current.request('GET $path', answer.statusCode, '', utf8.decode(answer.bodyBytes));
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

  /// What the API answered [what], [sent] being the JSON it was sent, once the case's record holds both (redix-api #216); a refusal throws.
  static Map<String, dynamic> _bodyOf(String what, http.Response answer, {String sent = ''}) {
    CaseRecord.current.request(what, answer.statusCode, sent, utf8.decode(answer.bodyBytes));
    if (answer.statusCode >= 300) {
      throw StateError('$what answered ${answer.statusCode}: ${answer.body}');
    }
    return answer.body.isEmpty ? {} : jsonDecode(utf8.decode(answer.bodyBytes)) as Map<String, dynamic>;
  }
}

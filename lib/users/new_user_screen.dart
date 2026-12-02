// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'permission_ticks.dart';
import 'table_ticks.dart';
import 'users.dart';
import '../ui/form_error.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';

/// The new user form (UC-007, redix-api #190 D11): their email, which adds the person it names or makes them, their name, what they are called in this project and their
/// mobile, none of these three required.
class NewUserScreen extends StatefulWidget {
  /// The form, adding to the project's [users], choosing among its [partners] whose capital the new one sees and ticking which of its [tables] they see
  /// (redix-api #106).
  const NewUserScreen({super.key, required this.users, required this.tables});

  /// The users the new one joins.
  final Users users;

  /// The project's tables, every one ticked until unticked (redix-api #106 D1).
  final ProjectTables tables;

  /// The screen's route.
  static const path = '/projects/:projectId/users/new';

  /// The route of this screen for the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/users/new';

  /// The user's name.
  static const nameKey = Key('newUser.name');

  /// The user's mobile.
  static const mobileKey = Key('newUser.mobile');

  /// The user's email, where a code to sign in reaches them (redix-api #190 R1).
  static const emailKey = Key('newUser.email');

  /// What they are called in this project (the owner, 9 Nov 2026).
  static const roleNameKey = Key('newUser.roleName');

  /// The button that adds the user.
  static const submitKey = Key('newUser.submit');

  /// The line that says why the user was refused.
  static const messageKey = Key('newUser.message');

  /// The tick of [permission]; See the project is always ticked.
  static Key permissionKey(Permission permission) => Key('newUser.${permission.name}');

  /// The heading over the permissions.
  static const permissionsHeadingKey = Key('newUser.permissionsHeading');

  @override
  State<NewUserScreen> createState() => _NewUserScreenState();
}

class _NewUserScreenState extends State<NewUserScreen> {
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _roleName = TextEditingController();
  var _message = '';
  final _ticked = {Permission.readProject};
  final _unseen = <String>{};

  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
  }

  /// Ticks or unticks [permission].
  void _tick(Permission permission, bool ticked) => setState(() => ticked ? _ticked.add(permission) : _ticked.remove(permission));

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _roleName.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    setState(() => _message = '');
    final refusal = await widget.users.create(_email.text, _name.text, _roleName.text, _mobile.text, _ticked, _unseen);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      context.pop();
      return;
    }
    setState(() => _message = refusal);
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    InputDecoration field(String label, {String helper = ''}) =>
        InputDecoration(labelText: label, helperText: helper.isEmpty ? null : helper, helperMaxLines: 2);
    return Scaffold(
      appBar: AppBar(title: Text(words.usersNew, key: ScreenTitle.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: NewUserScreen.messageKey),
              TextField(key: NewUserScreen.emailKey, controller: _email, autocorrect: false, keyboardType: TextInputType.emailAddress, decoration: field(words.usersEmail)),
              const SizedBox(height: 16),
              TextField(
                key: NewUserScreen.nameKey,
                controller: _name,
                decoration: field(words.usersName, helper: words.usersNameHint),
              ),
              const SizedBox(height: 16),
              TextField(key: NewUserScreen.roleNameKey, controller: _roleName, decoration: field(words.usersRoleName)),
              const SizedBox(height: 16),
              TextField(key: NewUserScreen.mobileKey, controller: _mobile, keyboardType: TextInputType.phone, decoration: field(words.usersMobile)),
              const SizedBox(height: 16),
              Text(words.permissionsTitle, key: NewUserScreen.permissionsHeadingKey, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              PermissionTicks(
                keyOf: NewUserScreen.permissionKey,
                holds: _ticked.contains,
                onChangedOf: (permission) => permission == Permission.readProject ? null : (ticked) => _tick(permission, ticked),
              ),
              ListenableBuilder(
                listenable: widget.tables,
                builder: (context, _) => TableTicks(
                  heading: words.usersTables,
                  hint: words.usersTablesHint,
                  categories: widget.tables.all,
                  sees: (tableId) => !_unseen.contains(tableId),
                  onChangedOf: (tableIds) => (ticked) => setState(() => ticked ? _unseen.removeAll(tableIds) : _unseen.addAll(tableIds)),
                ),
              ),
              const SizedBox(height: 24),
              ActOnce(builder: (once) => FilledButton(
                key: NewUserScreen.submitKey,
                onPressed: once(_add),
                style: formButtonStyle,
                child: Text(words.usersAdd, key: NewUserScreen.submitKey.label),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../projects/project.dart';
import '../config/app_config.dart';
import '../auth/permission.dart';
import '../ui/app_gap.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'holding_ticks.dart';
import 'table_ticks.dart';
import 'users.dart';
import '../ui/form_error.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';

/// The new user form (UC-007, redix-api #190 D11): their email, which adds the person it names or makes them, their name, what they are called in this project and their
/// mobile, none of these three required.
class NewUserScreen extends StatefulWidget {
  /// The form, adding to the project's [users], ticking which of its [tables] the new one sees (redix-api #106).
  const NewUserScreen({super.key, required this.project, required this.users, required this.tables});

  /// The project the person is added to.
  final Project project;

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
  final _ticked = {Permission.readProject, ...config.everyMember};
  final _unseen = <String>{};

  @override
  void initState() {
    super.initState();
    widget.tables.loadOnOpen();
  }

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
    return Scaffold(
      appBar: AppBar(title: Text(words.usersNew, key: ScreenTitle.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: NewUserScreen.messageKey),
              ..._details(words),
              const SizedBox(height: AppGap.large),
              HoldingTicks(
                project: widget.project,
                keyOf: NewUserScreen.permissionKey,
                headingKey: NewUserScreen.permissionsHeadingKey,
                ticked: _ticked,
                unseen: _unseen,
                tables: widget.tables,
                change: setState,
              ),
              const SizedBox(height: AppGap.larger),
              ActOnce(
                builder: (once) => FilledButton(
                  key: NewUserScreen.submitKey,
                  onPressed: once(_add),
                  style: formButtonStyle,
                  child: Text(words.usersAdd, key: NewUserScreen.submitKey.label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The new user's details: their email, name, role name, gray without nameRoles, and mobile.
  List<Widget> _details(Words words) {
    InputDecoration field(String label, {String helper = ''}) => InputDecoration(labelText: label, helperText: helper.isEmpty ? null : helper, helperMaxLines: 2);
    return [
      TextField(key: NewUserScreen.emailKey, controller: _email, autocorrect: false, keyboardType: TextInputType.emailAddress, decoration: field(words.usersEmail)),
      const SizedBox(height: AppGap.large),
      TextField(
        key: NewUserScreen.nameKey,
        controller: _name,
        decoration: field(words.usersName, helper: words.usersNameHint),
      ),
      const SizedBox(height: AppGap.large),
      TextField(
        key: NewUserScreen.roleNameKey,
        controller: _roleName,
        enabled: widget.project.may(Permission.nameRoles),
        decoration: field(words.usersRoleName, helper: widget.project.lacking(Permission.nameRoles, words)),
      ),
      const SizedBox(height: AppGap.large),
      TextField(key: NewUserScreen.mobileKey, controller: _mobile, keyboardType: TextInputType.phone, decoration: field(words.usersMobile)),
    ];
  }
}

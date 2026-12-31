// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../projects/members.dart';
import '../projects/project.dart';
import '../ui/confirm_dialog.dart';
import '../ui/messages.dart';
import '../words/word_getters.g.dart';
import '../words/words.dart';
import 'account.dart';
import 'account_dialog.dart';
import 'accounts.dart';
import 'accounts_screen.dart';
import '../format/parts_line.dart';
import '../ui/row_menu.dart';

/// What can be done to an account: its ⋮ menu, each choice gray without its permission (redix-api #208 R12). Delete stays in it gray, saying why, once something names the account (BR-15).
class AccountMenu extends StatelessWidget {
  /// The menu of [account] in [project], changed through [accounts], choosing a custodian among [members]; each entry gray without its own permission
  /// (redix-api #208 R12).
  const AccountMenu({super.key, required this.project, required this.account, required this.accounts, required this.members});

  /// The project the account is in.
  final Project project;

  /// The account.
  final Account account;

  /// The way to change it.
  final Accounts accounts;

  /// The people who can hold it.
  final Members members;

  void _askToDelete(BuildContext context) {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => ConfirmDialog(
        destroys: true,
        title: words.accountsDeleteQuestion,
        subject: account.name,
        explanation: words.accountsDeleteCannotUndo,
        confirmLabel: words.accountsDelete,
        onConfirm: () async {
          final refusal = await accounts.delete(account);
          showMessage(messenger, words, refusal.isEmpty ? WordKey.accountsDeleted : refusal);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return rowMenu(AccountsScreen.menuKey(account.id), [
      rowMenuItem(
        AccountsScreen.editKey,
        words.accountsEdit,
        () => showDialog<void>(context: context, builder: (_) => AccountDialog(account: account, accounts: accounts, members: members)),
        reason: project.refusal(Permission.editAccounts, words),
      ),
      if (account.isActive)
        rowMenuItem(AccountsScreen.disableKey, words.accountsDisable, () => showRefusalOf(context, accounts.disable(account)), reason: project.refusal(Permission.disableAccounts, words))
      else
        rowMenuItem(AccountsScreen.enableKey, words.accountsEnable, () => showRefusalOf(context, accounts.enable(account)), reason: project.refusal(Permission.disableAccounts, words)),
      rowMenuItem(
        AccountsScreen.deleteKey,
        words.accountsDelete,
        () => _askToDelete(context),
        reason: partsLine([project.refusal(Permission.deleteAccounts, words), if (account.isUsed) words.accountsAccountInUse]),
      ),
    ]);
  }
}

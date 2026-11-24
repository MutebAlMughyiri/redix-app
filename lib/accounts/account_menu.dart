// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../projects/members.dart';
import '../ui/confirm_dialog.dart';
import '../ui/messages.dart';
import '../words/words.dart';
import 'account.dart';
import 'account_dialog.dart';
import 'accounts.dart';
import 'accounts_screen.dart';
import '../ui/row_menu.dart';

/// What can be done to an account, for whoever keeps the settings: its ⋮ menu. Delete stays in it gray, saying why, once something names the account (BR-15).
class AccountMenu extends StatelessWidget {
  /// The menu of [account], changed through [accounts], choosing a custodian among [members].
  const AccountMenu({super.key, required this.account, required this.accounts, required this.members});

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
          showMessage(messenger, words, refusal.isEmpty ? 'accounts.deleted' : refusal);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return rowMenu(AccountsScreen.menuKey(account.id), [
      rowMenuItem(AccountsScreen.editKey, words.accountsEdit, () => showDialog<void>(context: context, builder: (_) => AccountDialog(account: account, accounts: accounts, members: members))),
      if (account.isActive)
        rowMenuItem(AccountsScreen.disableKey, words.accountsDisable, () => showRefusalOf(context, accounts.disable(account)))
      else
        rowMenuItem(AccountsScreen.enableKey, words.accountsEnable, () => showRefusalOf(context, accounts.enable(account))),
      rowMenuItem(AccountsScreen.deleteKey, words.accountsDelete, () => _askToDelete(context), reason: account.isUsed ? words.accountsAccountInUse : ''),
    ]);
  }
}

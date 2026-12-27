// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../ui/form_error.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../format/number_format.dart';
import '../projects/project.dart';
import '../ui/entry_field.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'reconciliation.dart';
import '../ui/act_once.dart';
import '../ui/reasoned_button.dart';
import '../format/parts_line.dart';

/// What each account and custody really holds (UC-041), with the total and the difference as they are typed, an account left empty at its books.
class ReconcileScreen extends StatefulWidget {
  /// The screen entering through [reconciliations] in [project].
  const ReconcileScreen({super.key, required this.project, required this.reconciliations});

  /// The address of the screen.
  static const path = '/projects/:projectId/reconcile';

  /// The address of the screen for the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/reconcile';

  /// The total as typed.
  static const totalKey = Key('reconcile.total');

  /// The difference as typed.
  static const differenceKey = Key('reconcile.difference');

  /// The button saving it.
  static const saveKey = Key('reconcile.save');

  /// The line saying why it was refused.
  static const messageKey = Key('reconcile.message');

  /// The field of the account [id].
  static Key balanceKey(String id) => Key('reconcile.balance.$id');

  /// The books' balance of the account [id].
  static Key booksKey(String id) => Key('reconcile.books.$id');

  /// The project.
  final Project project;

  /// The way to enter it.
  final Reconciliations reconciliations;

  @override
  State<ReconcileScreen> createState() => _ReconcileScreenState();
}

class _ReconcileScreenState extends State<ReconcileScreen> {
  late final _fields = {
    for (final row in widget.reconciliations.value.balances) row.accountId: TextEditingController(text: row.wasChecked ? formatPlain(row.actualBalance) : ''),
  };
  var _message = '';

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  /// The count as typed: an account left empty, or holding no number, at its books balance (findings row 588).
  Map<String, double> get _counted => {
    for (final MapEntry(key: accountId, value: field) in _fields.entries)
      if (!parseNumber(field.text).isNaN) accountId: parseNumber(field.text),
  };

  /// The accounts typed, each with its figure: one left empty is left out of the count and shows unchecked (the owner, 24 Nov 2026, redix-api #107 D1).
  Map<String, double> get _typedBalances => {
    for (final MapEntry(key: accountId, value: field) in _fields.entries)
      if (field.text.trim().isNotEmpty) accountId: parseNumber(field.text),
  };

  /// Sends the balances typed; one that is no number or has more than two decimals is refused here first, as the API refuses it (FR-24, redix-api #107 R2).
  Future<void> _save() async {
    final balances = _typedBalances;
    if (_fields.values.any((field) => field.text.trim().isNotEmpty && !isMoney(field.text))) {
      setState(() => _message = 'reconciliations.invalidAmount');
      return;
    }
    final refusal = await widget.reconciliations.enter(balances);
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
    final theme = Theme.of(context);
    final figures = widget.reconciliations.value;
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(words.reconciliationsEnterTitle, subject: widget.project.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: ReconcileScreen.messageKey),
            for (final row in figures.balances)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  entryField(key: ReconcileScreen.balanceKey(row.accountId), controller: _fields[row.accountId]!, label: row.accountName, isNumber: true, isSigned: true, onChanged: (_) => setState(() {})),
                  Text(labelled(words.reconciliationsBooks, formatMoney(row.booksBalance)), key: ReconcileScreen.booksKey(row.accountId), style: theme.textTheme.bodySmall),
                ],
              ),
            Text(labelled(words.reconciliationsActualTotal, formatMoney(figures.countedTotal(_counted))), key: ReconcileScreen.totalKey),
            Text(labelled(words.reconciliationsDifference, formatMoney(figures.differenceOf(_counted))), key: ReconcileScreen.differenceKey, style: theme.textTheme.titleMedium),
            ActOnce(
              builder: (once) => reasonedButton(
                FilledButton.new,
                ReconcileScreen.saveKey,
                words.reconciliationsSave,
                once(_save),
                reason: _typedBalances.isEmpty ? words.reconciliationsNothingCounted : '',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

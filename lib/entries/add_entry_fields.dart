// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../contractor_payments/contract_figures.dart';
import '../contracts/contract.dart';
import '../contracts/contract_standings.dart';
import '../expenses/account_field.dart';
import '../expenses/column_value_field.dart';
import '../expenses/invoice_section.dart';
import '../expenses/payment_method_field.dart';
import '../format/date_format.dart';
import '../projects/project.dart';
import '../settings/payment_methods.dart';
import '../structure/project_column.dart';
import '../structure/column_holds.dart';
import '../structure/project_columns.dart';
import '../ui/entry_field.dart';
import '../ui/form_section.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../ui/refusal_text.dart';
import '../words/words.dart';
import 'add_entry_form.dart';
import 'add_entry_keys.dart';
import 'movement_type.dart';

/// The fields إضافة قيد asks under the table chosen (UC-022, UC-027, redix-api #193, #230 B2): one for each project column the table ticks, in the table's order, each
/// putting what is typed or chosen into the form; nothing until a table that asks something is chosen. The screen opens, saves and picks.
class AddEntryFields extends StatelessWidget {
  /// The fields of [form] for an entry of [project], showing a contract's figures from [contracts], offering [paymentMethods] and asking [columns], shown as filled when
  /// [isReading], each saying what [errorOf] answers.
  const AddEntryFields({
    super.key,
    required this.form,
    required this.project,
    required this.contracts,
    required this.paymentMethods,
    required this.columns,
    required this.isReading,
    required this.errorOf,
    required this.onChanged,
    required this.onChooseDate,
    required this.onPickSupplier,
    required this.onCamera,
    required this.onFiles,
    required this.onReadAgain,
  });

  /// What the entry holds, which the fields show and fill.
  final AddEntryForm form;

  /// The project the entry belongs to.
  final Project project;

  /// The contracts whose figures a contract's payment shows.
  final ContractStandings contracts;

  /// The project's payment methods.
  final PaymentMethods paymentMethods;

  /// The project's columns, which say why they could not be read.
  final ProjectColumns columns;

  /// True while the entry is read only, when its file is shown with no way to take another (redix-app #90).
  final bool isReading;

  /// What the last save was refused over a column with; empty when it was not.
  final String Function(ProjectColumn column) errorOf;

  /// Called once a choice is put into [form], for the screen to draw again.
  final VoidCallback onChanged;

  /// Opens a date picker from the date given, calling back with the date chosen.
  final void Function(DateTime current, ValueChanged<DateTime> onChosen) onChooseDate;

  /// Opens the register to pick the supplier.
  final VoidCallback onPickSupplier;

  /// Opens the camera for the entry's file.
  final VoidCallback onCamera;

  /// Opens the phone's files for the entry's file.
  final VoidCallback onFiles;

  /// Reads again the lists the fields offer.
  final VoidCallback onReadAgain;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final fields = [..._listFailure(words), for (final column in form.asked) _field(context, column, words)];
    return fields.isEmpty ? const SizedBox.shrink() : FormSection(key: AddEntryKeys.columnsSectionKey, fields);
  }

  /// The contract of the table chosen; none for any other table.
  Contract get _contract => contracts.all.where((contract) => form.table.asksContract && contract.id == form.table.id).firstOrNull ?? Contract.none();

  Widget _textField(Key key, TextEditingController controller, ProjectColumn column, {bool isNumber = false, int maxLines = 1}) {
    final error = errorOf(column);
    return entryField(key: key, controller: controller, label: form.table.labelOf(column), isNumber: isNumber, maxLines: maxLines, errorText: error.isEmpty ? null : error);
  }

  /// The field of [column], by what it holds (redix-api #193, R15).
  Widget _field(BuildContext context, ProjectColumn column, Words words) => switch (column.holds) {
    ColumnHolds.entryDate => PickerField(key: AddEntryKeys.dateKey, label: form.table.labelOf(column), value: formatDate(form.date), onTap: () => onChooseDate(form.date, (date) => form.date = date)),
    ColumnHolds.movement => _movementField(context, column, words),
    ColumnHolds.entryAmount => _amountField(column),
    ColumnHolds.description => _textField(AddEntryKeys.descriptionKey, form.description, column, maxLines: 2),
    ColumnHolds.supplier => _supplierField(context, column, words),
    ColumnHolds.paymentMethod => PaymentMethodField(
      choice: form.payment,
      label: form.table.labelOf(column),
      isRequired: form.table.requires(column),
      paymentMethods: paymentMethods,
      error: errorOf(column),
      onChanged: onChanged,
    ),
    ColumnHolds.account => AccountField(
      choice: form.payment,
      label: form.table.labelOf(column),
      accounts: form.accounts,
      paymentMethods: paymentMethods,
      error: errorOf(column),
      onChanged: onChanged,
    ),
    ColumnHolds.agreement => _agreementField(context, column, words),
    ColumnHolds.toggle => _toggleField(column),
    ColumnHolds.file => InvoiceSection(
      project: project,
      file: form.file.picked,
      emptyLabel: form.table.labelOf(column),
      message: form.file.message,
      onCamera: onCamera,
      onFiles: onFiles,
      isReading: isReading,
    ),
    ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list => ColumnValueField(
      column: column,
      label: form.table.labelOf(column),
      value: form.valueOf(column),
      error: errorOf(column),
      onChanged: (value) => form.columnValues[column.key] = value,
      onChooseDate: onChooseDate,
    ),
  };

  /// «نوع الحركة», as radio buttons: none chosen until the person says (redix-api #211 D2, findings row 517).
  Widget _movementField(BuildContext context, ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(form.table.labelOf(column), key: AddEntryKeys.movementKey.label, style: Theme.of(context).textTheme.titleSmall),
      RadioGroup<MovementType>(
        key: AddEntryKeys.movementKey,
        groupValue: form.movement,
        onChanged: (movement) {
          form.movement = movement ?? form.movement;
          onChanged();
        },
        child: Column(
          children: [
            for (final movement in [if (!form.table.requires(column)) MovementType.none, ...MovementType.choices])
              RadioListTile<MovementType>(
                key: AddEntryKeys.movementChoiceKey(movement),
                contentPadding: EdgeInsets.zero,
                value: movement,
                title: Text(words.text(movement.wordKey), key: AddEntryKeys.movementChoiceKey(movement).title),
              ),
          ],
        ),
      ),
      if (errorOf(column) case final error when error.isNotEmpty) refusalText(context, error, AddEntryKeys.movementErrorKey),
    ],
  );

  /// A toggle, «نعم أو لا»: off on a new entry, never required (redix-api #211 R16); ticking it redraws a contract's figures.
  Widget _toggleField(ProjectColumn column) => CheckboxListTile(
    key: AddEntryKeys.columnKey(column.key),
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(form.table.labelOf(column), key: AddEntryKeys.columnKey(column.key).title),
    value: form.valueOf(column) == ProjectColumn.on,
    onChanged: (ticked) {
      form.columnValues[column.key] = ticked ?? false ? ProjectColumn.on : '';
      onChanged();
    },
  );

  /// The amount, and for a contract's payment the contract's figures with it counted under it.
  Widget _amountField(ProjectColumn column) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      _textField(AddEntryKeys.amountKey, form.amount, column, isNumber: true),
      if (form.table.asksContract)
        // Only the contract's figures follow the amount as it is typed; a keystroke draws them again, never the whole form (redix-api findings row 404).
        ListenableBuilder(listenable: Listenable.merge([contracts, form.amount]), builder: (_, _) => _contract.isNone ? const SizedBox.shrink() : ContractFigures(contract: _contract, counted: (form.isOutside ? 0 : form.counted) - form.saved.heldBy(form.table.id))),
    ],
  );

  /// The supplier, from the register (BR-19).
  Widget _supplierField(BuildContext context, ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PickerField(key: AddEntryKeys.supplierKey, label: form.table.labelOf(column), value: form.supplier.name, onTap: onPickSupplier),
      if (form.supplier.id.isNotEmpty) Text(form.supplier.detailsIn(words), key: AddEntryKeys.supplierDetailsKey, style: Theme.of(context).textTheme.bodySmall),
      if (errorOf(column) case final error when error.isNotEmpty) refusalText(context, error, AddEntryKeys.supplierErrorKey),
    ],
  );

  /// Inside the contract, or outside it.
  Widget _agreementField(BuildContext context, ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(form.table.labelOf(column), key: AddEntryKeys.kindKey.label, style: Theme.of(context).textTheme.titleSmall),
      SegmentedButton<bool>(
        key: AddEntryKeys.kindKey,
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(words.contractorPaymentsInside, key: AddEntryKeys.insideKey)),
          ButtonSegment(value: true, label: Text(words.contractorPaymentsOutside, key: AddEntryKeys.outsideKey)),
        ],
        selected: {form.isOutside},
        onSelectionChanged: (selected) {
          form.isOutside = selected.single;
          onChanged();
        },
      ),
      Text(words.contractorPaymentsOutsideExplain, key: AddEntryKeys.outsideExplainKey, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  /// Why the table's columns, or a list its form offers, could not be read, with a way to read them again; nothing when all were.
  List<Widget> _listFailure(Words words) => [
    for (final message in [columns.message, form.accounts.message, paymentMethods.message].where((message) => message.isNotEmpty).take(1)) ...[
      Text(words.text(message), key: AddEntryKeys.listMessageKey),
      OutlinedButton(key: AddEntryKeys.retryKey, onPressed: onReadAgain, child: Text(words.commonRetry, key: AddEntryKeys.retryKey.label)),
    ],
  ];
}

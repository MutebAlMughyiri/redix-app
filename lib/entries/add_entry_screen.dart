// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'opened_entry.dart';
import 'package:go_router/go_router.dart';

import '../accounts/offered_accounts.dart';
import '../attachments/attachment_screen.dart';
import '../attachments/attachments.dart';
import '../attachments/file_kind.dart';
import '../attachments/phone_files.dart';
import '../attachments/picked_file.dart';
import '../contractor_payments/contract_figures.dart';
import '../contracts/contract.dart';
import '../contracts/contract_standings.dart';
import '../expenses/account_field.dart';
import '../expenses/column_value_field.dart';
import '../expenses/entry_date.dart';
import '../expenses/invoice_section.dart';
import '../expenses/payment_method_field.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../projects/project.dart';
import '../settings/payment_methods.dart';
import '../structure/project_column.dart';
import '../structure/project_columns.dart';
import '../suppliers/supplier.dart';
import '../suppliers/supplier_picker.dart';
import '../suppliers/suppliers.dart';
import '../ui/busy.dart';
import '../ui/entry_field.dart';
import '../ui/form_section.dart';
import '../ui/part_keys.dart';
import '../ui/picker_field.dart';
import '../words/words.dart';
import 'add_entry_form.dart';
import 'add_entry_keys.dart';
import 'entry_tables.dart';
import 'movement_type.dart';
import 'table_picker.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import 'entry_row.dart';
import '../approvals/approvals.dart';
import 'entry_share.dart';
import 'entry_recording.dart';
import 'opened_entry_actions.dart';
import '../ui/form_error.dart';
import '../ui/refusal_text.dart';
import '../ui/act_once.dart';

/// إضافة قيد (UC-022, UC-027, redix-app #84, redix-api #110, #193): one form adds an entry to any table, and the table chosen says what it is. It asks its table, then every
/// project column the table ticks, in the table's order (D7, redix-api #196): the date, the account and the amount, which every table has, and the description, the movement
/// type, the supplier, the payment method, inside or outside the contract, the file, toggles and values of its own, only where the table ticks them, the file where its column
/// stands (findings row 518).
/// A contract's payment shows the contract's figures under its amount, where going beyond its value only warns. The amount, typed above zero, counts below zero when the entry
/// sets its table's one minus column on (findings row 517). It is saved as a draft or sent for approval: a draft can wait for the required columns; sending cannot.
class AddEntryScreen extends StatefulWidget {
  /// The screen entering an entry in [project], recorded through [recording], into one of [tables], showing a contract's figures from [contracts], picking from [accounts] or
  /// [revenueAccounts], [paymentMethods] and [suppliers], asking the project's [columns] each table ticks, keeping the file through [attachments]
  /// from what [capture] gives, and offering to share it, read through [opened], once recorded.
  const AddEntryScreen({
    super.key,
    this.editingId = '',
    this.isReading = false,
    this.rejectionReason = '',
    this.scope = const EntryScope(),
    required this.sharedFile,
    required this.project,
    required this.recording,
    required this.tables,
    required this.contracts,
    required this.accounts,
    required this.paymentMethods,
    required this.suppliers,
    required this.columns,
    required this.attachments,
    required this.capture,
    required this.openEntry,
    required this.approvals,
    required this.restore,
    required this.readAgain,
    required this.revenueAccounts,
  });

  /// The entry being changed; empty for a new one.
  final String editingId;

  /// True to open [editingId] read only, as it was filled, until تعديل turns it into the form (redix-app #90).
  final bool isReading;

  /// The file it starts with, shared from another app (UC-046); none otherwise. The camera opens only when asked (the owner, 8 Nov 2026).
  final PickedFile sharedFile;

  /// Why it was rejected; empty otherwise.
  final String rejectionReason;

  /// The tables a new entry is kept to, as a report screen's «إضافة قيد» names them, starting in the first (redix-api #228); one naming none keeps every table and
  /// starts in none.
  final EntryScope scope;

  /// The project the entry belongs to.
  final Project project;

  /// The way to record it.
  final EntryRecording recording;

  /// The tables it may go into.
  final EntryTables tables;

  /// The contracts the signed-in user sees, for the figures of a contract's table, which a recorder reads without See contracts (redix-api findings row 637).
  final ContractStandings contracts;

  /// What the signed-in user may pay an expense from.
  final OfferedAccounts accounts;

  /// The project's payment methods.
  final PaymentMethods paymentMethods;

  /// The register a supplier comes from.
  final Suppliers suppliers;

  /// The project's columns, which each table ticks (redix-api #196 R3).
  final ProjectColumns columns;

  /// The way to keep the file.
  final Attachments attachments;

  /// The phone's camera and files.
  final PhoneFiles capture;

  /// Makes the entry read by its id: an entry read only says where it stands and offers what can be done to it from it, whichever list opened it (findings row 201), and
  /// a recorded one is shared from it. Each page makes its own, so a page opened over it, from a notification, never shows or acts on another entry (findings row 684).
  final OpenedEntry Function() openEntry;

  /// The entries waiting for a decision, through which an entry read only is approved (the owner, 9 Nov 2026).
  final Approvals approvals;

  /// Brings back an approved entry removed here, from the bar after this page has closed (redix-api #119, findings row 684).
  final Future<String> Function(EntryRow entry) restore;

  /// Reads again what the project's other lists and figures show, after an approved entry removed here is brought back from the bar: the newest entries are read by [restore]
  /// itself, so they are read once (redix-api #119, redix-app #122 R7).
  final Future<void> Function() readAgain;

  /// The accounts revenue may come into, which a recorder reads without See accounts (redix-api findings row 637).
  final OfferedAccounts revenueAccounts;

  /// The screen's route, under its project's home, so a link that opens it has the home behind it to come back to (redix-app #86 D3).
  static const path = 'entries/new';

  /// The route of a new entry in the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/entries/new';

  /// The route of a new entry in the project [projectId] kept to [scope] (redix-api #228).
  static String scopedPathOf(String projectId, EntryScope scope) => Uri(path: pathOf(projectId), queryParameters: scope.query).toString();

  /// The route of a new entry in the project [projectId] with the shared file.
  static String sharedPathOf(String projectId) => '/projects/$projectId/entries/new?shared=1';

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  late final _opened = widget.openEntry();
  late final _form = AddEntryForm(
    editingId: widget.editingId,
    today: () => widget.project.todayBy(widget.tables.clock),
    columns: widget.columns,
    expenseAccounts: widget.accounts,
    revenueAccounts: widget.revenueAccounts,
    paymentMethods: widget.paymentMethods,
  );
  var _message = '';
  var _refusedColumn = '';
  late var _reading = widget.isReading;

  @override
  void initState() {
    super.initState();
    if (widget.editingId.isEmpty) {
      widget.tables.loadOnOpen();
      widget.contracts.loadOnOpen();
      widget.accounts.loadOnOpen();
      widget.revenueAccounts.loadOnOpen();
    }
    if (!widget.scope.keepsEvery) {
      widget.tables.addListener(_chooseFirstInScope);
    }
    widget.paymentMethods.loadOnOpen();
    widget.columns.loadOnOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    widget.tables.removeListener(_chooseFirstInScope);
    _form.dispose();
    _opened.dispose();
    super.dispose();
  }

  Future<void> _start() {
    if (widget.editingId.isNotEmpty) {
      return _openEntry();
    }
    return widget.sharedFile.isNone ? Future.value() : _takeFrom(() async => widget.sharedFile);
  }

  /// Fills the form from the entry being changed (UC-033), in its table, whatever its kind, reading the lists it needs once - not first on opening
  /// as a new entry does (findings row 402). Its amount shows as typed, above zero, under its movement type (redix-api UC-013).
  Future<void> _openEntry() async {
    final saved = await widget.recording.read(widget.editingId);
    final chosen = widget.suppliers.search.chosen(saved.supplierId);
    await Future.wait([widget.tables.load(), widget.contracts.load(), widget.accounts.load(), widget.revenueAccounts.load(), chosen, _opened.open(widget.editingId)]);
    final supplier = await chosen;
    if (!mounted || saved.isNone) {
      return;
    }
    final table = widget.tables.tableOf(saved.tableId);
    setState(() {
      _form.saved = saved;
      _form.supplier = supplier.id.isEmpty ? Supplier.kept(saved.supplierId, _row.supplierName) : supplier;
      _form.isOutside = saved.isOutsideContract;
      _form.description.text = saved.description;
      _form.payment
        ..accountId = saved.accountId
        ..paymentMethodId = saved.paymentMethodId;
      _form.date = saved.date;
      _form.movement = saved.movement;
      _form.amount.text = formatPlain(saved.amount.abs());
      _form.file.attachmentId = saved.attachmentId;
      _form.columnValues.addAll(saved.columnValues);
    });
    if (saved.attachmentId.isNotEmpty) {
      final kept = await whileBusy(context, widget.attachments.read(saved.attachmentId));
      if (mounted) {
        setState(() => _form.file.showKept(kept));
      }
    }
    if (!table.isNone) {
      _chooseTable(table);
    }
  }

  Future<void> _takeFrom(Future<PickedFile> Function() source) async {
    final file = await source();
    if (!mounted) {
      return;
    }
    setState(() => _form.file.take(file));
  }

  /// Puts a new entry in the first table on offer [AddEntryScreen.scope] keeps once the tables are read, then listens no more (redix-api #228).
  void _chooseFirstInScope() {
    final first = widget.tables.firstOf(widget.scope.holds);
    if (!first.isNone) {
      widget.tables.removeListener(_chooseFirstInScope);
      _chooseTable(first);
    }
  }

  /// Puts the entry in [table]; what was typed under a column it asks too stays.
  void _chooseTable(EntryTable table) => setState(() {
    _form.table = table;
    _refusedColumn = '';
  });

  Future<void> _pickSupplier() async {
    final picked = await SupplierPicker.show(context, widget.project, widget.suppliers);
    if (picked.id.isNotEmpty && mounted) {
      setState(() => _form.supplier = picked);
    }
  }

  Future<void> _chooseDate(DateTime current, ValueChanged<DateTime> onChosen) async {
    final chosen = await pickEntryDate(context, widget.project, widget.tables.clock, current);
    if (mounted) {
      setState(() => onChosen(chosen));
    }
  }

  void _readListsAgain() {
    widget.tables.load();
    _form.accounts.load();
    widget.paymentMethods.load();
    widget.columns.load();
  }

  /// The contract of the table chosen; none for any other table.
  Contract get _contract => widget.contracts.all.where((contract) => _form.table.asksContract && contract.id == _form.table.id).firstOrNull ?? Contract.none();

  Future<Recorded> _record(bool submit) async {
    final title = _form.table.label;
    final refusal = _form.asks(ColumnHolds.file) ? await whileBusy(context, _form.file.keep(widget.attachments)) : '';
    if (refusal == 'attachments.noConnection') {
      return widget.recording.keep(_form.body(submit), _form.file.picked, editing: widget.editingId, title: title, details: _form.supplier.name);
    }
    if (refusal.isNotEmpty) {
      return Recorded(refusal: refusal);
    }
    return widget.recording.record(_form.body(submit), editing: widget.editingId, title: title, details: _form.supplier.name);
  }

  /// Says [wordKey] once the entry [entryId] is kept by the API, offering to share it (redix-app #83, R1). Everything the action needs is taken now, since the screen closes.
  void _offerShare(ScaffoldMessengerState messenger, Words words, String wordKey, String entryId) {
    final (capture, project, openEntry) = (widget.capture, widget.project, widget.openEntry);
    showMessage(messenger, words, wordKey, actionLabel: words.entriesShare, onAction: () => EntryShare.shareSaved(capture, project, openEntry(), entryId, words));
  }

  Future<void> _save(bool submit) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final wrong = _form.whatIsWrong(submit);
    final recorded = wrong.refusal.isNotEmpty ? Recorded(refusal: wrong.refusal, refusedColumnKey: wrong.columnKey) : await _record(submit);
    if (!mounted) {
      return;
    }
    if (recorded.refusal.isEmpty) {
      final sent = recorded.wasOverrun ? 'contractorPayments.savedOverrun' : (submit ? 'expenses.sent' : 'expenses.saved');
      if (recorded.wasKept) {
        showMessage(messenger, words, 'expenses.keptOnPhone');
      } else {
        _offerShare(messenger, words, sent, _form.entryId);
      }
      context.pop(true);
      return;
    }
    setState(() {
      _message = recorded.refusal;
      _refusedColumn = recorded.refusedColumnKey;
    });
  }

  /// What the last save was refused over [column] with, in [words]; empty when it was not.
  String _errorOf(ProjectColumn column, Words words) => _refusedColumn == column.key ? words.text(_message) : '';

  Widget _textField(Key key, TextEditingController controller, ProjectColumn column, {bool isNumber = false, int maxLines = 1}) {
    final error = _errorOf(column, Words.of(context));
    return entryField(key: key, controller: controller, label: _form.table.labelOf(column), isNumber: isNumber, maxLines: maxLines, errorText: error.isEmpty ? null : error);
  }

  /// Which table it goes into, and why it was rejected or when it was entered.
  List<Widget> _whatItIsFor(Words words) => [
    if (widget.rejectionReason.isNotEmpty) refusalText(context, labelled(words.entriesReason, widget.rejectionReason), AddEntryKeys.rejectionKey),
    TablePicker(key: AddEntryKeys.tableKey, tables: widget.tables, chosen: _form.table, onChanged: _chooseTable, keeps: widget.scope.holds),
    if (!_row.isNone) Text(labelled(words.entriesEnteredAt, formatMoment(widget.project.clockOf(_row.enteredAt))), key: AddEntryKeys.enteredAtKey, style: Theme.of(context).textTheme.bodySmall),
  ];

  /// The field of [column], by what it holds (redix-api #193, R15).
  Widget _field(ProjectColumn column, Words words) {
    void draw() => setState(() {});
    return switch (column.holds) {
      ColumnHolds.entryDate => PickerField(key: AddEntryKeys.dateKey, label: _form.table.labelOf(column), value: formatDate(_form.date), onTap: () => _chooseDate(_form.date, (date) => _form.date = date)),
      ColumnHolds.movement => _movementField(column, words),
      ColumnHolds.entryAmount => _amountField(column),
      ColumnHolds.description => _textField(AddEntryKeys.descriptionKey, _form.description, column, maxLines: 2),
      ColumnHolds.supplier => _supplierField(column, words),
      ColumnHolds.paymentMethod => PaymentMethodField(
        choice: _form.payment,
        label: _form.table.labelOf(column),
        isRequired: _form.table.requires(column),
        paymentMethods: widget.paymentMethods,
        error: _errorOf(column, words),
        onChanged: draw,
      ),
      ColumnHolds.account => AccountField(
        choice: _form.payment,
        label: _form.table.labelOf(column),
        accounts: _form.accounts,
        paymentMethods: widget.paymentMethods,
        error: _errorOf(column, words),
        onChanged: draw,
      ),
      ColumnHolds.agreement => _agreementField(column, words),
      ColumnHolds.toggle => _toggleField(column),
      ColumnHolds.file => InvoiceSection(
        project: widget.project,
        file: _form.file.picked,
        emptyLabel: _form.table.labelOf(column),
        message: _form.file.message,
        onCamera: () => _takeFrom(() => whileBusy(context, widget.capture.fromCamera())),
        onFiles: () => _takeFrom(() => whileBusy(context, widget.capture.fromFiles())),
        isReading: _reading,
      ),
      ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list => ColumnValueField(
        column: column,
        label: _form.table.labelOf(column),
        value: _form.valueOf(column),
        error: _errorOf(column, words),
        onChanged: (value) => _form.columnValues[column.key] = value,
        onChooseDate: _chooseDate,
      ),
    };
  }

  /// «نوع الحركة», as radio buttons: none chosen until the person says (redix-api #211 D2, findings row 517).
  Widget _movementField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(_form.table.labelOf(column), key: AddEntryKeys.movementKey.label, style: Theme.of(context).textTheme.titleSmall),
      RadioGroup<MovementType>(
        key: AddEntryKeys.movementKey,
        groupValue: _form.movement,
        onChanged: (movement) => setState(() => _form.movement = movement ?? _form.movement),
        child: Column(
          children: [
            for (final movement in [if (!_form.table.requires(column)) MovementType.none, ...MovementType.choices])
              RadioListTile<MovementType>(
                key: AddEntryKeys.movementChoiceKey(movement),
                contentPadding: EdgeInsets.zero,
                value: movement,
                title: Text(words.text(movement.wordKey), key: AddEntryKeys.movementChoiceKey(movement).title),
              ),
          ],
        ),
      ),
      if (_errorOf(column, words) case final error when error.isNotEmpty) refusalText(context, error, AddEntryKeys.movementErrorKey),
    ],
  );

  /// A toggle, «نعم أو لا»: off on a new entry, never required (redix-api #211 R16); ticking it redraws a contract's figures.
  Widget _toggleField(ProjectColumn column) => CheckboxListTile(
    key: AddEntryKeys.columnKey(column.key),
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(_form.table.labelOf(column), key: AddEntryKeys.columnKey(column.key).title),
    value: _form.valueOf(column) == ProjectColumn.on,
    onChanged: (ticked) => setState(() => _form.columnValues[column.key] = ticked ?? false ? ProjectColumn.on : ''),
  );

  /// The amount, and for a contract's payment the contract's figures with it counted under it.
  Widget _amountField(ProjectColumn column) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      _textField(AddEntryKeys.amountKey, _form.amount, column, isNumber: true),
      if (_form.table.asksContract)
        // Only the contract's figures follow the amount as it is typed; a keystroke draws them again, never the whole form (redix-api findings row 404).
        ListenableBuilder(listenable: Listenable.merge([widget.contracts, _form.amount]), builder: (_, _) => _contract.isNone ? const SizedBox.shrink() : ContractFigures(contract: _contract, counted: (_form.isOutside ? 0 : _form.counted) - _form.saved.heldBy(_form.table.id))),
    ],
  );

  /// The supplier, from the register (BR-19).
  Widget _supplierField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PickerField(key: AddEntryKeys.supplierKey, label: _form.table.labelOf(column), value: _form.supplier.name, onTap: _pickSupplier),
      if (_form.supplier.id.isNotEmpty) Text(_form.supplier.detailsIn(words), key: AddEntryKeys.supplierDetailsKey, style: Theme.of(context).textTheme.bodySmall),
      if (_errorOf(column, words) case final error when error.isNotEmpty) refusalText(context, error, AddEntryKeys.supplierErrorKey),
    ],
  );

  /// Inside the contract, or outside it.
  Widget _agreementField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(_form.table.labelOf(column), key: AddEntryKeys.kindKey.label, style: Theme.of(context).textTheme.titleSmall),
      SegmentedButton<bool>(
        key: AddEntryKeys.kindKey,
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(words.contractorPaymentsInside, key: AddEntryKeys.insideKey)),
          ButtonSegment(value: true, label: Text(words.contractorPaymentsOutside, key: AddEntryKeys.outsideKey)),
        ],
        selected: {_form.isOutside},
        onSelectionChanged: (selected) => setState(() => _form.isOutside = selected.single),
      ),
      Text(words.contractorPaymentsOutsideExplain, key: AddEntryKeys.outsideExplainKey, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  /// Why the table's columns, or a list its form offers, could not be read, with a way to read them again; nothing when all were.
  List<Widget> _listFailure(Words words) => [
    for (final message in [widget.columns.message, _form.accounts.message, widget.paymentMethods.message].where((message) => message.isNotEmpty).take(1)) ...[
      Text(words.text(message), key: AddEntryKeys.listMessageKey),
      OutlinedButton(key: AddEntryKeys.retryKey, onPressed: _readListsAgain, child: Text(words.commonRetry, key: AddEntryKeys.retryKey.label)),
    ],
  ];

  /// The entry read only, as the lists show it, read by its id (findings row 201); none until it answers.
  EntryRow get _row => _opened.value;

  /// The page's title: «قيد 312» for an entry read, by its number (redix-api #128, AC-54.4), «قيد» until it answers; Add entry or its change otherwise.
  String get _title {
    final words = Words.of(context);
    if (_reading) {
      return _row.isNone ? words.entriesView : _row.numberIn(words);
    }
    return widget.editingId.isEmpty ? words.entriesNew : words.entriesEdit;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_opened, widget.accounts, widget.revenueAccounts, widget.paymentMethods, widget.columns]),
      builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: ScreenTitle(_title, subject: widget.project.name),
        actions: [
          if (_reading && !_row.isNone)
            IconButton(key: AddEntryKeys.shareKey, tooltip: words.entriesShare, icon: Icon(Icons.share_outlined, key: AddEntryKeys.shareKey.icon), onPressed: () => EntryShare.share(widget.capture, widget.project, _row, words)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: AddEntryKeys.messageKey),
            if (_reading && !_row.isNone) _standing(words),
            IgnorePointer(ignoring: _reading, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _entryFields(words))),
            if (_reading) ..._files(words),
            const SizedBox(height: 16),
            if (!_reading) _formActions(words) else if (!_row.isNone)
              OpenedEntryActions(project: widget.project, approvals: widget.approvals, opened: _opened, restore: widget.restore, readAgain: widget.readAgain, description: _form.description, onEdit: () => setState(() => _reading = false)),
          ],
        ),
      ),
      ),
    );
  }

  /// Every file an entry read only holds, the oldest first, each «فاتورة · 15/11/2026», opening as a file opens anywhere in the app (redix-app #115, AC-49.10, D7).
  List<Widget> _files(Words words) => [
    for (final file in _form.saved.attachments)
      ListTile(
        key: AddEntryKeys.fileKey(file.attachmentId),
        leading: Icon(FileKind.of(file.contentType).icon, key: AddEntryKeys.fileKey(file.attachmentId).icon),
        title: Text(partsLine([words.text(file.role.wordKey), formatDate(widget.project.clockOf(file.uploadedAt))]), key: AddEntryKeys.fileKey(file.attachmentId).title),
        onTap: () => context.push(AttachmentScreen.pathOf(widget.project.id, file.attachmentId, fileName: file.fileName), extra: file.contentType),
      ),
  ];

  /// Where an entry read only stands, in its status's color (redix-app #90).
  Widget _standing(Words words) {
    final status = _row.status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(words.text(_row.status.wordKey), key: AddEntryKeys.statusKey, style: TextStyle(color: status.isMarked ? status.color.of(context) : null, fontWeight: FontWeight.w600)),
    );
  }

  /// Send and Save draft, under the form.
  Widget _formActions(Words words) => ActOnce(builder: (once) => Row(
    spacing: 8,
    children: [
      Expanded(
        flex: 2,
        child: FilledButton(key: AddEntryKeys.sendKey, onPressed: _form.noAccountForMethod ? null : once(() => _save(true)), child: Text(words.expensesSend, key: AddEntryKeys.sendKey.label)),
      ),
      Expanded(
        child: OutlinedButton(key: AddEntryKeys.draftKey, onPressed: once(() => _save(false)), child: Text(words.expensesSaveDraft, key: AddEntryKeys.draftKey.label)),
      ),
    ],
  ));

  /// What is asked: the table, then its columns in their order, the file among them where its column stands (findings row 518).
  List<Widget> _entryFields(Words words) {
    final fields = [..._listFailure(words), for (final column in _form.asked) _field(column, words)];
    return [
      FormSection(key: AddEntryKeys.forSectionKey, _whatItIsFor(words)),
      if (fields.isNotEmpty) FormSection(key: AddEntryKeys.columnsSectionKey, fields),
    ];
  }
}

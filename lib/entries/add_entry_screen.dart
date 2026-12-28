// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'opened_entry.dart';
import '../accounts/account.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../accounts/offered_accounts.dart';
import '../attachments/attachment_screen.dart';
import '../attachments/attachments.dart';
import '../attachments/file_kind.dart';
import '../attachments/invoice_capture.dart';
import '../attachments/picked_file.dart';
import '../config/app_config.dart';
import '../contractor_payments/contract_figures.dart';
import '../contracts/contract.dart';
import '../contracts/contract_standings.dart';
import '../expenses/account_field.dart';
import '../expenses/column_value_field.dart';
import '../expenses/entry_date.dart';
import '../expenses/invoice_section.dart';
import '../expenses/payment_choice.dart';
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
import 'entry_tables.dart';
import 'movement_type.dart';
import 'table_picker.dart';
import '../ui/messages.dart';
import '../ui/screen_title.dart';
import 'entry_row.dart';
import 'saved_entry.dart';
import '../approvals/approvals.dart';
import 'entry_share.dart';
import 'entry_recording.dart';
import 'opened_entry_actions.dart';
import '../attachments/entry_file.dart';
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
  final InvoiceCapture capture;

  /// Makes the entry read by its id: an entry read only says where it stands and offers what can be done to it from it, whichever list opened it (findings row 201), and
  /// a recorded one is shared from it. Each page makes its own, so a page opened over it, from a notification, never shows or acts on another entry (findings row 684).
  final OpenedEntry Function() openEntry;

  /// The entries waiting for a decision, through which an entry read only is approved (the owner, 9 Nov 2026).
  final Approvals approvals;

  /// Brings back an approved entry removed here, from the bar after this page has closed (redix-api #119, findings row 684).
  final Future<String> Function(EntryRow entry) restore;

  /// Reads again what the project's lists and figures show, after an approved entry removed here is brought back from the bar (redix-api #119).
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

  /// The button that opens the camera.
  static const cameraKey = Key('addEntry.camera');

  /// The button that opens the phone's files.
  static const filesKey = Key('addEntry.files');

  /// The picture of the file taken.
  static const invoicePictureKey = Key('addEntry.invoicePicture');

  /// The name of the file taken, or what to take.
  static const invoiceNameKey = Key('addEntry.invoiceName');

  /// The line that says why the file was not taken.
  static const invoiceMessageKey = Key('addEntry.invoiceMessage');

  /// The line of the file [attachmentId] on an entry read only, which opens it (redix-app #115, AC-49.10).
  static Key fileKey(String attachmentId) => Key('addEntry.file.$attachmentId');

  /// Why the entry being changed was rejected.
  static const rejectionKey = Key('addEntry.rejection');

  /// The table.
  static const tableKey = Key('addEntry.table');

  /// The supplier.
  static const supplierKey = Key('addEntry.supplier');

  /// What is wrong with it.
  static const supplierErrorKey = Key('addEntry.supplierError');

  /// What is known of that supplier.
  static const supplierDetailsKey = Key('addEntry.supplierDetails');

  /// The date.
  static const dateKey = Key('addEntry.date');

  /// «وقت الإدخال», when an opened entry was entered (findings row 416).
  static const enteredAtKey = Key('addEntry.enteredAt');

  /// «نوع الحركة».
  static const movementKey = Key('addEntry.movement');

  /// The choice of [movement] in it.
  static Key movementChoiceKey(MovementType movement) => Key('addEntry.movement.${movement.name}');

  /// What is wrong with it.
  static const movementErrorKey = Key('addEntry.movementError');

  /// The amount.
  static const amountKey = Key('addEntry.amount');

  /// The contract's value.
  static const valueKey = Key('addEntry.value');

  /// What was paid on the contract.
  static const paidKey = Key('addEntry.paid');

  /// What waits for approval on the contract, when anything does.
  static const pendingKey = Key('addEntry.pending');

  /// What remains of the contract after this payment.
  static const remainingKey = Key('addEntry.remaining');

  /// The bar of how much of the contract is reached.
  static const progressKey = Key('addEntry.progress');

  /// The warning that this payment goes beyond the contract's value.
  static const overrunKey = Key('addEntry.overrun');

  /// Inside the contract, on the switch of what a payment is.
  static const insideKey = Key('addEntry.inside');

  /// Outside the contract, on the same switch.
  static const outsideKey = Key('addEntry.outside');

  /// The line that says what outside the contract means.
  static const outsideExplainKey = Key('addEntry.outsideExplain');

  /// «الوصف», the entry's one description (redix-api #129 D1).
  static const descriptionKey = Key('addEntry.description');

  /// The button that sends it for approval.
  static const sendKey = Key('addEntry.send');

  /// The button that saves it as a draft.
  static const draftKey = Key('addEntry.draft');

  /// The line that says why it was refused.
  static const messageKey = Key('addEntry.message');

  /// The line that says a list the form needs, or the table's columns, could not be read.
  static const listMessageKey = Key('addEntry.listMessage');

  /// The button that reads them again.
  static const retryKey = Key('addEntry.retry');

  /// The field of the column [key] that keeps a value of its own (redix-api #129).
  static Key columnKey(String key) => Key('addEntry.column.$key');

  /// The section asking which table the entry goes into.
  static const forSectionKey = Key('addEntry.forSection');

  /// The section asking the table's columns.
  static const columnsSectionKey = Key('addEntry.columnsSection');

  /// The choice [choiceId] of the list column [key].
  static Key columnOptionKey(String key, String choiceId) => Key('addEntry.columnOption.$key.$choiceId');

  /// The choice of inside the contract or outside it.
  static const kindKey = Key('addEntry.kind');

  /// Where an entry read only stands, in its status's color (redix-app #90).
  static const statusKey = Key('addEntry.status');

  /// The button turning an entry read only into the form: تعديل, or تصحيح once rejected.
  static const changeKey = Key('addEntry.change');

  /// The line saying why an entry read only cannot be changed.
  static const cannotChangeKey = Key('addEntry.cannotChange');

  /// The button sending a draft read only for approval.
  static const sendDraftKey = Key('addEntry.sendDraft');

  /// The button removing an approved entry softly, which reads حذف (the owner, 9 Nov 2026; redix-api #119).
  static const removeKey = Key('addEntry.remove');

  /// «تعديل الوصف», changing the description alone, an approved entry's too, gray without «وصف القيود» (AC-50.2, redix-api findings row 525); its field is
  /// [PartKeys.field].
  static const describeKey = Key('addEntry.describe');

  /// The button approving an entry read only that waits, beside تعديل; grayed for whoever may not approve (the owner, 9 Nov 2026).
  static const approveKey = Key('addEntry.approve');

  /// The title bar's button sharing an entry read only (redix-app #83).
  static const shareKey = Key('addEntry.share');

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  late final _entryId = widget.editingId.isEmpty ? const Uuid().v7() : widget.editingId;
  late final _opened = widget.openEntry();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _columnValues = <String, String>{};
  final _file = EntryFile();
  var _table = EntryTable.none();
  var _supplier = Supplier.none();
  late var _date = widget.project.todayBy(widget.tables.clock);
  var _movement = MovementType.none;
  var _isOutside = false;
  final _payment = PaymentChoice();
  var _message = '';
  var _refusedColumn = '';
  late var _reading = widget.isReading;
  var _saved = SavedEntry.none();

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
    for (final controller in [_amount, _description]) {
      controller.dispose();
    }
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
      _saved = saved;
      _supplier = supplier.id.isEmpty ? Supplier.kept(saved.supplierId, _row.supplierName) : supplier;
      _isOutside = saved.isOutsideContract;
      _description.text = saved.description;
      _payment
        ..accountId = saved.accountId
        ..paymentMethodId = saved.paymentMethodId;
      _date = saved.date;
      _movement = saved.movement;
      _amount.text = formatPlain(saved.amount.abs());
      _file.attachmentId = saved.attachmentId;
      _columnValues.addAll(saved.columnValues);
    });
    if (saved.attachmentId.isNotEmpty) {
      final kept = await whileBusy(context, widget.attachments.read(saved.attachmentId));
      if (mounted) {
        setState(() => _file.showKept(kept));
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
    setState(() => _file.take(file));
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
    _table = table;
    _refusedColumn = '';
  });

  Future<void> _pickSupplier() async {
    final picked = await SupplierPicker.show(context, widget.project, widget.suppliers);
    if (picked.id.isNotEmpty && mounted) {
      setState(() => _supplier = picked);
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
    _accounts.load();
    widget.paymentMethods.load();
    widget.columns.load();
  }

  /// The project's columns the table asks of an entry in it, in the project's one order (redix-api #196 D3).
  Iterable<ProjectColumn> get _asked => widget.columns.all.where((column) => _table.asks(column.key));

  /// Whether a column of the table holds [holds].
  bool _asks(ColumnHolds holds) => _asked.any((column) => column.holds == holds);

  /// The accounts the table's entry may use.
  OfferedAccounts get _accounts => _table.isExpense ? widget.accounts : widget.revenueAccounts;

  /// The accounts the entry may go through, as its form offers them (redix-app #109).
  List<Account> get _offered => _payment.offeredIn(_accounts.all, widget.paymentMethods.all);

  /// True while the payment method pays from no account the user may use: it cannot be sent (R8).
  bool get _noAccountForMethod => _accounts.all.any((account) => account.isActive) && _offered.isEmpty;

  String get _accountId => _payment.chosenAccountIn(_offered);

  double get _typedAmount {
    final number = parseNumber(_amount.text);
    return number.isNaN ? 0 : number;
  }

  /// The amount as the entry counts it: as typed, below zero when it sets its table's one minus column on - a toggle ticked, «نوع الحركة» at «سحب مبلغ» - as the
  /// API's entries.Request.Counted counts it (findings row 517).
  double get _counted => _asked.any(_setsOn) ? -_typedAmount : _typedAmount;

  bool _setsOn(ProjectColumn column) => switch (column.holds) {
    ColumnHolds.movement => _movement == MovementType.minus,
    ColumnHolds.toggle => _valueOf(column) == ProjectColumn.on,
    ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list || ColumnHolds.entryDate || ColumnHolds.entryAmount ||
        ColumnHolds.description || ColumnHolds.supplier || ColumnHolds.account || ColumnHolds.paymentMethod || ColumnHolds.agreement || ColumnHolds.file => false,
  };

  /// The contract of the table chosen; none for any other table.
  Contract get _contract => widget.contracts.all.where((contract) => _table.asksContract && contract.id == _table.id).firstOrNull ?? Contract.none();

  /// What is sent for the entry, whatever its table (redix-api #110): what every entry has, what its table's columns ask, and the values they keep (redix-api #193).
  Map<String, Object> _body(bool submit) => {
    'id': _entryId,
    if (!_table.isNone) ...{'itemId': _table.itemId, 'tableId': _table.id},
    'date': apiDate(_date),
    if (_asks(ColumnHolds.movement) && _movement != MovementType.none) 'movement': _movement.name,
    if (_amount.text.trim().isNotEmpty) 'amount': parseNumber(_amount.text),
    if (_asks(ColumnHolds.description)) 'description': _description.text,
    if (_asks(ColumnHolds.supplier) && _supplier.id.isNotEmpty) 'supplierId': _supplier.id,
    if (_accountId.isNotEmpty) 'accountId': _accountId,
    if (_asks(ColumnHolds.paymentMethod) && _payment.paymentMethodId.isNotEmpty) 'paymentMethodId': _payment.paymentMethodId,
    if (_asks(ColumnHolds.agreement)) 'isOutsideContract': _isOutside,
    if (_asks(ColumnHolds.file) && _file.attachmentId.isNotEmpty) 'attachmentId': _file.attachmentId,
    'columnValues': {for (final column in _asked.where((column) => column.holds.isValue)) column.key: column.holds.toSend(_valueOf(column))},
    'submit': submit,
    'lastChange': _saved.lastChange,
  };

  /// The value typed for [column]; empty for none.
  String _valueOf(ProjectColumn column) => _columnValues[column.key] ?? '';

  /// Whether nothing was given for [column], by what it holds.
  bool _isEmpty(ProjectColumn column) => switch (column.holds) {
    ColumnHolds.description => _description.text.trim().isEmpty,
    ColumnHolds.supplier => _supplier.id.isEmpty,
    ColumnHolds.account => _accountId.isEmpty,
    ColumnHolds.paymentMethod => _payment.paymentMethodId.isEmpty,
    ColumnHolds.file => _file.picked.isNone && _file.attachmentId.isEmpty,
    ColumnHolds.movement => _movement == MovementType.none,
    ColumnHolds.entryDate || ColumnHolds.entryAmount || ColumnHolds.agreement => false,
    ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list || ColumnHolds.toggle => _valueOf(column).trim().isEmpty,
  };

  /// What stops this being sent as it stands, as the API refuses it, and the key of the column it is about, in the API's order (redix-api #107 R2): no table; an amount that is
  /// no number or has more than two decimals; a description longer than an entry keeps (BR-11); an amount not above zero (redix-api UC-013); a value its column refuses (FR-41); or,
  /// when [submit], the first of the required columns left empty, the movement type among them (redix-api #211 D2). The refusal is empty when nothing does.
  ({String refusal, String columnKey}) _whatIsWrong(bool submit) {
    String keyOf(Iterable<ProjectColumn> columns) => columns.map((column) => column.key).firstOrNull ?? '';
    if (_table.isNone) {
      return (refusal: 'expenses.unknownTable', columnKey: '');
    }
    if (_amount.text.trim().isNotEmpty && !isMoney(_amount.text)) {
      return (refusal: 'expenses.invalidAmount', columnKey: '');
    }
    if (_noAccountForMethod) {
      return (refusal: 'expenses.accountNotOffered', columnKey: '');
    }
    if (config.isTooLong(_description.text, Limit.entryDescription)) {
      return (refusal: 'expenses.invalidDescription', columnKey: '');
    }
    if (_typedAmount <= 0) {
      return (refusal: 'expenses.invalidAmount', columnKey: '');
    }
    final unfit = keyOf(_asked.where((column) => column.holds.isValue && !_isEmpty(column) && !column.holds.accepts(_valueOf(column).trim())));
    if (unfit.isNotEmpty) {
      return (refusal: 'expenses.invalidColumnValue', columnKey: unfit);
    }
    final empty = keyOf(_asked.where((column) => submit && _table.requires(column) && _isEmpty(column)));
    return (refusal: empty.isEmpty ? '' : 'expenses.requiredColumnMissing', columnKey: empty);
  }

  Future<String> _record(bool submit) async {
    final title = _table.label;
    final refusal = _asks(ColumnHolds.file) ? await whileBusy(context, _file.keep(widget.attachments)) : '';
    if (refusal == 'attachments.noConnection') {
      return widget.recording.keep(_body(submit), _file.picked, editing: widget.editingId, title: title, details: _supplier.name);
    }
    if (refusal.isNotEmpty) {
      return refusal;
    }
    return widget.recording.record(_body(submit), editing: widget.editingId, title: title, details: _supplier.name);
  }

  /// Says [wordKey] once the entry [entryId] is kept by the API, offering to share it (redix-app #83, R1). Everything the action needs is taken now, since the screen closes.
  void _offerShare(ScaffoldMessengerState messenger, Words words, String wordKey, String entryId) {
    final (capture, project, openEntry) = (widget.capture, widget.project, widget.openEntry);
    showMessage(messenger, words, wordKey, actionLabel: words.entriesShare, onAction: () => EntryShare.shareSaved(capture, project, openEntry(), entryId, words));
  }

  Future<void> _save(bool submit) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final wrong = _whatIsWrong(submit);
    final refusal = wrong.refusal.isNotEmpty ? wrong.refusal : await _record(submit);
    if (!mounted) {
      return;
    }
    if (refusal.isEmpty) {
      final sent = widget.recording.wasOverrun ? 'contractorPayments.savedOverrun' : (submit ? 'expenses.sent' : 'expenses.saved');
      if (widget.recording.wasKept) {
        showMessage(messenger, words, 'expenses.keptOnPhone');
      } else {
        _offerShare(messenger, words, sent, _entryId);
      }
      context.pop(true);
      return;
    }
    setState(() {
      _message = refusal;
      _refusedColumn = wrong.refusal.isNotEmpty ? wrong.columnKey : widget.recording.refusedColumnKey;
    });
  }

  /// What the last save was refused over [column] with, in [words]; empty when it was not.
  String _errorOf(ProjectColumn column, Words words) => _refusedColumn == column.key ? words.text(_message) : '';

  Widget _textField(Key key, TextEditingController controller, ProjectColumn column, {bool isNumber = false, int maxLines = 1}) {
    final error = _errorOf(column, Words.of(context));
    return entryField(key: key, controller: controller, label: _table.labelOf(column), isNumber: isNumber, maxLines: maxLines, errorText: error.isEmpty ? null : error);
  }

  /// Which table it goes into, and why it was rejected or when it was entered.
  List<Widget> _whatItIsFor(Words words) => [
    if (widget.rejectionReason.isNotEmpty) refusalText(context, labelled(words.entriesReason, widget.rejectionReason), AddEntryScreen.rejectionKey),
    TablePicker(key: AddEntryScreen.tableKey, tables: widget.tables, chosen: _table, onChanged: _chooseTable, keeps: widget.scope.holds),
    if (!_row.isNone) Text(labelled(words.entriesEnteredAt, formatMoment(widget.project.clockOf(_row.enteredAt))), key: AddEntryScreen.enteredAtKey, style: Theme.of(context).textTheme.bodySmall),
  ];

  /// The field of [column], by what it holds (redix-api #193, R15).
  Widget _field(ProjectColumn column, Words words) {
    void draw() => setState(() {});
    return switch (column.holds) {
      ColumnHolds.entryDate => PickerField(key: AddEntryScreen.dateKey, label: _table.labelOf(column), value: formatDate(_date), onTap: () => _chooseDate(_date, (date) => _date = date)),
      ColumnHolds.movement => _movementField(column, words),
      ColumnHolds.entryAmount => _amountField(column),
      ColumnHolds.description => _textField(AddEntryScreen.descriptionKey, _description, column, maxLines: 2),
      ColumnHolds.supplier => _supplierField(column, words),
      ColumnHolds.paymentMethod => PaymentMethodField(
        choice: _payment,
        label: _table.labelOf(column),
        isRequired: _table.requires(column),
        paymentMethods: widget.paymentMethods,
        error: _errorOf(column, words),
        onChanged: draw,
      ),
      ColumnHolds.account => AccountField(
        choice: _payment,
        label: _table.labelOf(column),
        accounts: _accounts,
        paymentMethods: widget.paymentMethods,
        error: _errorOf(column, words),
        onChanged: draw,
      ),
      ColumnHolds.agreement => _agreementField(column, words),
      ColumnHolds.toggle => _toggleField(column),
      ColumnHolds.file => InvoiceSection(
        project: widget.project,
        file: _file.picked,
        emptyLabel: _table.labelOf(column),
        message: _file.message,
        onCamera: () => _takeFrom(() => whileBusy(context, widget.capture.fromCamera())),
        onFiles: () => _takeFrom(() => whileBusy(context, widget.capture.fromFiles())),
        isReading: _reading,
      ),
      ColumnHolds.text || ColumnHolds.number || ColumnHolds.money || ColumnHolds.date || ColumnHolds.list => ColumnValueField(
        column: column,
        label: _table.labelOf(column),
        value: _valueOf(column),
        error: _errorOf(column, words),
        onChanged: (value) => _columnValues[column.key] = value,
        onChooseDate: _chooseDate,
      ),
    };
  }

  /// «نوع الحركة», as radio buttons: none chosen until the person says (redix-api #211 D2, findings row 517).
  Widget _movementField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(_table.labelOf(column), key: AddEntryScreen.movementKey.label, style: Theme.of(context).textTheme.titleSmall),
      RadioGroup<MovementType>(
        key: AddEntryScreen.movementKey,
        groupValue: _movement,
        onChanged: (movement) => setState(() => _movement = movement ?? _movement),
        child: Column(
          children: [
            for (final movement in [if (!_table.requires(column)) MovementType.none, ...MovementType.choices])
              RadioListTile<MovementType>(
                key: AddEntryScreen.movementChoiceKey(movement),
                contentPadding: EdgeInsets.zero,
                value: movement,
                title: Text(words.text(movement.wordKey), key: AddEntryScreen.movementChoiceKey(movement).title),
              ),
          ],
        ),
      ),
      if (_errorOf(column, words) case final error when error.isNotEmpty) refusalText(context, error, AddEntryScreen.movementErrorKey),
    ],
  );

  /// A toggle, «نعم أو لا»: off on a new entry, never required (redix-api #211 R16); ticking it redraws a contract's figures.
  Widget _toggleField(ProjectColumn column) => CheckboxListTile(
    key: AddEntryScreen.columnKey(column.key),
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(_table.labelOf(column), key: AddEntryScreen.columnKey(column.key).title),
    value: _valueOf(column) == ProjectColumn.on,
    onChanged: (ticked) => setState(() => _columnValues[column.key] = ticked ?? false ? ProjectColumn.on : ''),
  );

  /// The amount, and for a contract's payment the contract's figures with it counted under it.
  Widget _amountField(ProjectColumn column) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      _textField(AddEntryScreen.amountKey, _amount, column, isNumber: true),
      if (_table.asksContract)
        // Only the contract's figures follow the amount as it is typed; a keystroke draws them again, never the whole form (redix-api findings row 404).
        ListenableBuilder(listenable: Listenable.merge([widget.contracts, _amount]), builder: (_, _) => _contract.isNone ? const SizedBox.shrink() : ContractFigures(contract: _contract, counted: (_isOutside ? 0 : _counted) - _saved.heldBy(_table.id))),
    ],
  );

  /// The supplier, from the register (BR-19).
  Widget _supplierField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PickerField(key: AddEntryScreen.supplierKey, label: _table.labelOf(column), value: _supplier.name, onTap: _pickSupplier),
      if (_supplier.id.isNotEmpty) Text(_supplier.detailsIn(words), key: AddEntryScreen.supplierDetailsKey, style: Theme.of(context).textTheme.bodySmall),
      if (_errorOf(column, words) case final error when error.isNotEmpty) refusalText(context, error, AddEntryScreen.supplierErrorKey),
    ],
  );

  /// Inside the contract, or outside it.
  Widget _agreementField(ProjectColumn column, Words words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(_table.labelOf(column), key: AddEntryScreen.kindKey.label, style: Theme.of(context).textTheme.titleSmall),
      SegmentedButton<bool>(
        key: AddEntryScreen.kindKey,
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(words.contractorPaymentsInside, key: AddEntryScreen.insideKey)),
          ButtonSegment(value: true, label: Text(words.contractorPaymentsOutside, key: AddEntryScreen.outsideKey)),
        ],
        selected: {_isOutside},
        onSelectionChanged: (selected) => setState(() => _isOutside = selected.single),
      ),
      Text(words.contractorPaymentsOutsideExplain, key: AddEntryScreen.outsideExplainKey, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  /// Why the table's columns, or a list its form offers, could not be read, with a way to read them again; nothing when all were.
  List<Widget> _listFailure(Words words) => [
    for (final message in [widget.columns.message, _accounts.message, widget.paymentMethods.message].where((message) => message.isNotEmpty).take(1)) ...[
      Text(words.text(message), key: AddEntryScreen.listMessageKey),
      OutlinedButton(key: AddEntryScreen.retryKey, onPressed: _readListsAgain, child: Text(words.commonRetry, key: AddEntryScreen.retryKey.label)),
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
            IconButton(key: AddEntryScreen.shareKey, tooltip: words.entriesShare, icon: Icon(Icons.share_outlined, key: AddEntryScreen.shareKey.icon), onPressed: () => EntryShare.share(widget.capture, widget.project, _row, words)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: AddEntryScreen.messageKey),
            if (_reading && !_row.isNone) _standing(words),
            IgnorePointer(ignoring: _reading, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _entryFields(words))),
            if (_reading) ..._files(words),
            const SizedBox(height: 16),
            if (!_reading) _formActions(words) else if (!_row.isNone)
              OpenedEntryActions(project: widget.project, approvals: widget.approvals, opened: _opened, restore: widget.restore, readAgain: widget.readAgain, description: _description, onEdit: () => setState(() => _reading = false)),
          ],
        ),
      ),
      ),
    );
  }

  /// Every file an entry read only holds, the oldest first, each «فاتورة · 15/11/2026», opening as a file opens anywhere in the app (redix-app #115, AC-49.10, D7).
  List<Widget> _files(Words words) => [
    for (final file in _saved.attachments)
      ListTile(
        key: AddEntryScreen.fileKey(file.attachmentId),
        leading: Icon(FileKind.of(file.contentType).icon, key: AddEntryScreen.fileKey(file.attachmentId).icon),
        title: Text(partsLine([words.text(file.role.wordKey), formatDate(widget.project.clockOf(file.uploadedAt))]), key: AddEntryScreen.fileKey(file.attachmentId).title),
        onTap: () => context.push(AttachmentScreen.pathOf(widget.project.id, file.attachmentId, fileName: file.fileName), extra: file.contentType),
      ),
  ];

  /// Where an entry read only stands, in its status's color (redix-app #90).
  Widget _standing(Words words) {
    final status = _row.status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(words.text(_row.status.wordKey), key: AddEntryScreen.statusKey, style: TextStyle(color: status.isMarked ? status.color.of(context) : null, fontWeight: FontWeight.w600)),
    );
  }

  /// Send and Save draft, under the form.
  Widget _formActions(Words words) => ActOnce(builder: (once) => Row(
    spacing: 8,
    children: [
      Expanded(
        flex: 2,
        child: FilledButton(key: AddEntryScreen.sendKey, onPressed: _noAccountForMethod ? null : once(() => _save(true)), child: Text(words.expensesSend, key: AddEntryScreen.sendKey.label)),
      ),
      Expanded(
        child: OutlinedButton(key: AddEntryScreen.draftKey, onPressed: once(() => _save(false)), child: Text(words.expensesSaveDraft, key: AddEntryScreen.draftKey.label)),
      ),
    ],
  ));

  /// What is asked: the table, then its columns in their order, the file among them where its column stands (findings row 518).
  List<Widget> _entryFields(Words words) {
    final fields = [..._listFailure(words), for (final column in _asked) _field(column, words)];
    return [
      FormSection(key: AddEntryScreen.forSectionKey, _whatItIsFor(words)),
      if (fields.isNotEmpty) FormSection(key: AddEntryScreen.columnsSectionKey, fields),
    ];
  }
}

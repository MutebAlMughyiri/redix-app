// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../attachments/attachment_screen.dart';
import '../attachments/attachment.dart';
import '../attachments/attachments.dart';
import '../attachments/invoice_capture.dart';
import '../format/number_format.dart';
import '../projects/project.dart';
import '../structure/item_picker.dart';
import '../structure/offered_items.dart';
import '../ui/busy.dart';
import '../ui/change_dialog.dart';
import '../ui/part_keys.dart';
import '../words/words.dart';
import 'contract.dart';
import 'contracts.dart';
import 'contracts_screen.dart';
import '../ui/refusal_text.dart';
import '../ui/entry_field.dart';

/// Asks for a contract's name, its item and its terms; a contract names no contractor (redix-api #196 G10, #197).
class ContractDialog extends StatefulWidget {
  /// The dialog amending [contract], or adding one when it is [Contract.none], through [contracts] of [project], picking from [items], and keeping its documents through [attachments] from what [capture] picks.
  const ContractDialog({super.key, required this.contract, required this.project, required this.contracts, required this.items, required this.attachments, required this.capture});

  /// The contract this dialog amends.
  final Contract contract;

  /// The project it belongs to, whose items and documents it offers.
  final Project project;

  /// The way to change it.
  final Contracts contracts;

  /// The expense items.
  final OfferedItems items;

  /// The way to keep a document.
  final Attachments attachments;

  /// The phone's files.
  final InvoiceCapture capture;

  @override
  State<ContractDialog> createState() => _ContractDialogState();
}

class _ContractDialogState extends State<ContractDialog> {
  late final _value = TextEditingController(text: widget.contract.value == 0 ? '' : formatPlain(widget.contract.value));
  late final _unitPrice = TextEditingController(text: widget.contract.unitPrice == 0 ? '' : formatPlain(widget.contract.unitPrice));
  late final _quantity = TextEditingController(text: widget.contract.quantity == 0 ? '' : formatPlain(widget.contract.quantity));
  late final _notes = TextEditingController(text: widget.contract.notes);
  late final _name = TextEditingController(text: widget.contract.name);
  late var _itemId = widget.contract.itemId;
  late var _itemName = widget.contract.itemName;
  final _addedDocuments = <Attachment>[];
  var _documentMessage = '';

  bool get _isNew => widget.contract.id.isEmpty;

  @override
  void dispose() {
    _value.dispose();
    _unitPrice.dispose();
    _quantity.dispose();
    _notes.dispose();
    _name.dispose();
    super.dispose();
  }

  double _optional(String typed) => typed.trim().isEmpty ? 0 : parseNumber(typed);

  /// Whether [typed], left empty for none, is an amount not below zero with at most two decimals, as a contract's unit price and quantity are kept.
  static bool _isOptionalMoney(String typed) => typed.trim().isEmpty || (isMoney(typed) && parseNumber(typed) >= 0);

  /// The contract as typed, or the word key of what stops it as it stands, as the API's refusal answers it, in its order (UC-020, redix-api #107 R2, #197 R6): a
  /// value, a unit price or a quantity below zero or with more than two decimals; a value left empty is none set yet.
  Future<String> _save() async {
    final value = _optional(_value.text);
    final unitPrice = _optional(_unitPrice.text);
    final quantity = _optional(_quantity.text);
    if (!_isOptionalMoney(_value.text)) {
      return 'contracts.invalidValue';
    }
    if (!_isOptionalMoney(_unitPrice.text)) {
      return 'contracts.invalidUnitPrice';
    }
    if (!_isOptionalMoney(_quantity.text)) {
      return 'contracts.invalidQuantity';
    }
    final terms = (name: _name.text, value: value, unitPrice: unitPrice, quantity: quantity, notes: _notes.text, attachmentIds: [for (final document in _addedDocuments) document.id]);
    return _isNew ? widget.contracts.add(_itemId, terms) : widget.contracts.amend(widget.contract, terms, _itemId);
  }

  Future<void> _addDocument() async {
    final file = await whileBusy(context, widget.capture.fromAnyFile());
    if (!mounted) {
      return;
    }
    final refusal = file.isNone ? file.failure : await whileBusy(context, widget.attachments.keepDocument(file));
    if (!mounted) {
      return;
    }
    setState(() {
      _documentMessage = refusal;
      if (!file.isNone && refusal.isEmpty) {
        _addedDocuments.add(widget.attachments.kept);
      }
    });
  }

  List<Widget> _documents(Words words) => [
    const SizedBox(height: 16),
    Text(words.contractsDocuments, key: ContractsScreen.documentsHeadingKey, style: Theme.of(context).textTheme.titleSmall),
    for (final document in [...widget.contract.documents, ..._addedDocuments])
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          key: ContractsScreen.openDocumentKey(document.id),
          onPressed: () => context.push(AttachmentScreen.pathOf(widget.project.id, document.id, fileName: document.fileName), extra: document.contentType),
          child: Text(document.fileName, key: ContractsScreen.documentKey(document.id)),
        ),
      ),
    const SizedBox(height: 8),
    Tooltip(
      message: widget.project.refusal(Permission.attachContractDocuments, words),
      child: OutlinedButton(
        key: ContractsScreen.addDocumentKey,
        onPressed: widget.project.mayChange(Permission.attachContractDocuments) ? _addDocument : null,
        child: Text(words.contractsAddDocument, key: ContractsScreen.addDocumentKey.label),
      ),
    ),
    if (_documentMessage.isNotEmpty) refusalText(context, words.text(_documentMessage), ContractsScreen.documentMessageKey),
  ];

  Widget _item(Words words) => ItemPicker(
      key: ContractsScreen.itemKey,
      items: widget.items,
      label: words.contractsItem,
      itemName: _itemName,
      onChanged: (item) => setState(() {
        _itemId = item.id;
        _itemName = item.name;
      }),
    );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return ChangeDialog(
      title: _isNew ? words.contractsNew : words.contractsEdit,
      saveLabel: _isNew ? words.contractsNew : words.contractsSave,
      onSave: _save,
      children: [
        TextField(
          key: ContractsScreen.tableNameKey,
          controller: _name,
          autofocus: _isNew,
          decoration: InputDecoration(labelText: words.tablesName),
        ),
        const SizedBox(height: 16),
        _item(words),
        const SizedBox(height: 16),
        entryField(key: ContractsScreen.valueKey, controller: _value, label: words.contractsContractValue, isNumber: true),
        const SizedBox(height: 16),
        entryField(key: ContractsScreen.unitPriceKey, controller: _unitPrice, label: words.contractsUnitPrice, isNumber: true),
        const SizedBox(height: 16),
        entryField(key: ContractsScreen.quantityKey, controller: _quantity, label: words.contractsQuantity, isNumber: true),
        const SizedBox(height: 16),
        TextField(
          key: ContractsScreen.notesKey,
          controller: _notes,
          maxLines: 3,
          decoration: InputDecoration(labelText: words.contractsNotes),
        ),
        ..._documents(words),
      ],
    );
  }
}

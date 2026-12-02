// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../format/date_format.dart';
import '../ui/part_keys.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'projects.dart';
import '../format/parts_line.dart';
import '../templates/templates.dart';
import '../ui/typed_names.dart';
import '../ui/form_error.dart';
import '../ui/picker_field.dart';
import '../ui/form_button_style.dart';
import '../ui/act_once.dart';

/// The form that registers a project (UC-006, UC-066), for whoever is signed in (redix-api #190 R15): its name, its start date, its units and its partners. The project then
/// waits for the admin.
class NewProjectScreen extends StatefulWidget {
  /// The form, adding to [projects], its structure from one of [templates].
  const NewProjectScreen({super.key, required this.projects, required this.templates});

  /// The projects the new one joins.
  final Projects projects;

  /// The templates its structure may come from: the default and the user's own (redix-api #111 D1).
  final Templates templates;

  /// The screen's route.
  static const path = '/projects/new';

  /// The project's name.
  static const nameKey = Key('newProject.name');

  /// The start date, which opens the date picker.
  static const startDateKey = Key('newProject.startDate');

  /// The project's description, optional (redix-api 93).
  static const descriptionKey = Key('newProject.description');

  /// Where the categories and items are copied from: the default template, or one of the user's own (AC-05.2, redix-api #111 D1).
  static const structureSourceKey = Key('newProject.structureSource');

  /// The next unit's name.
  static const unitNameKey = Key('newProject.unitName');

  /// The button that adds the unit to the list.
  static const addUnitKey = Key('newProject.addUnit');

  /// The button that sends the project for approval.
  static const submitKey = Key('newProject.submit');

  /// The line that says why the project was refused.
  static const messageKey = Key('newProject.message');

  /// The unit added [number]th, from 0, which keeps its key when another is swiped off.
  static Key unitKey(int number) => Key('newProject.unit.$number');


  /// The heading over the units.
  static const unitsHeadingKey = Key('newProject.unitsHeading');

  /// The next partner's name (redix-api #109).
  static const partnerNameKey = Key('newProject.partnerName');

  /// The button that adds the partner to the list.
  static const addPartnerKey = Key('newProject.addPartner');

  /// The partner added [number]th, from 0.
  static Key partnerKey(int number) => Key('newProject.partner.$number');


  /// The heading over the partners.
  static const partnersHeadingKey = Key('newProject.partnersHeading');

  /// The choice of the template [id] to copy the structure from; the default's is empty.
  static Key structureSourceOptionKey(String id) => Key('newProject.structureSource.$id');

  @override
  State<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<NewProjectScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _units = NameList();
  final _partners = NameList();
  var _structureSourceId = '';
  var _startDate = DateUtils.dateOnly(DateTime.now());
  var _message = '';

  @override
  void initState() {
    super.initState();
    widget.templates.loadOnOpen();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _units.dispose();
    _partners.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(context: context, initialDate: _startDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _create() async {
    setState(() => _message = '');
    final refusal = await widget.projects.create(_name.text, _startDate, _units.all, _partners.all, _description.text, structureSourceId: _structureSourceId);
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
      appBar: AppBar(title: Text(words.projectsNew, key: ScreenTitle.titleKey)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message.isNotEmpty) FormError(text: words.text(_message), textKey: NewProjectScreen.messageKey),
              TextField(
                key: NewProjectScreen.nameKey,
                controller: _name,
                decoration: InputDecoration(labelText: words.projectsName),
              ),
              const SizedBox(height: 16),
              TextField(
                key: NewProjectScreen.descriptionKey,
                controller: _description,
                minLines: 2,
                maxLines: 6,
                maxLength: config.fieldLengthOf(Limit.projectDescription),
                decoration: InputDecoration(labelText: words.projectsDescription),
              ),
              const SizedBox(height: 16),
              PickerField(key: NewProjectScreen.startDateKey, label: words.projectsStartDate, value: formatDate(_startDate), onTap: _pickStartDate),
              const SizedBox(height: 24),
              TypedNames(
                names: _units,
                heading: words.projectsUnits,
                label: words.projectsUnitName,
                addLabel: words.projectsAddUnit,
                headingKey: NewProjectScreen.unitsHeadingKey,
                fieldKey: NewProjectScreen.unitNameKey,
                addKey: NewProjectScreen.addUnitKey,
                rowKey: NewProjectScreen.unitKey,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 24),
              TypedNames(
                names: _partners,
                heading: words.partnersTitle,
                label: words.partnersName,
                addLabel: words.partnersNew,
                headingKey: NewProjectScreen.partnersHeadingKey,
                fieldKey: NewProjectScreen.partnerNameKey,
                addKey: NewProjectScreen.addPartnerKey,
                rowKey: NewProjectScreen.partnerKey,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 24),
              ListenableBuilder(
                listenable: widget.templates,
                builder: (context, _) => DropdownButtonFormField<String>(
                  key: NewProjectScreen.structureSourceKey,
                  initialValue: _structureSourceId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: words.projectsStructureSource),
                  items: [
                    DropdownMenuItem(key: NewProjectScreen.structureSourceOptionKey(''), value: '', child: Text(words.projectsDefaultTemplate, key: NewProjectScreen.structureSourceOptionKey('').label)),
                    for (final template in widget.templates.mine)
                      DropdownMenuItem(
                        key: NewProjectScreen.structureSourceOptionKey(template.id),
                        value: template.id,
                        child: Text(partsLine([template.name, words.templatesMine]), key: NewProjectScreen.structureSourceOptionKey(template.id).label),
                      ),
                  ],
                  onChanged: (id) => setState(() => _structureSourceId = id ?? ''),
                ),
              ),
              const SizedBox(height: 24),
              ActOnce(builder: (once) => FilledButton(
                key: NewProjectScreen.submitKey,
                onPressed: once(_create),
                style: formButtonStyle,
                child: Text(words.projectsCreate, key: NewProjectScreen.submitKey.label),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

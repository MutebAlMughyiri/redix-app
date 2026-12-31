// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import '../auth/permission.dart';
import '../attachments/phone_files.dart';
import '../reports/report_files.dart';
import '../words/word_getters.g.dart';
import 'description_section.dart';
import 'location_line.dart';
import '../project_files/project_file_buttons.dart';
import 'project_id_line.dart';
import 'sells_switch.dart';
import 'time_zone_line.dart';
import 'time_zones.dart';
import 'units_section.dart';
import '../ui/picker_sheet.dart';
import '../ui/reasoned_button.dart';

import '../format/date_format.dart';
import '../format/parts_line.dart';
import '../ui/confirm_dialog.dart';
import '../ui/one_field_dialog.dart';
import '../ui/part_keys.dart';
import '../ui/messages.dart';
import '../ui/row_menu.dart';
import '../ui/screen_title.dart';
import '../words/words.dart';
import 'project.dart';
import 'projects.dart';
import '../ui/app_color.dart';
import 'project_status_chip.dart';
import '../ui/app_gap.dart';

/// More info (معلومات المشروع, redix-api 93): the project's own record on one page, its name, start date, status, units and description. Everyone in the project reads it;
/// whoever manages it renames it, adds, renames and deletes units, keeps its description and closes it, while it is open (AC-04.1). Whoever handles its files exports
/// its tables, imports a project file (UC-071), archives it and retrieves an archive over it (UC-073) from here, as the web's More info does (the owner, 8 Dec 2026).
class ProjectInfoScreen extends StatefulWidget {
  /// The page of [project], read live from [projects], which is also the way to change it, picking a project file or an archive through [capture] and handing its
  /// files over through [files].
  const ProjectInfoScreen({super.key, required this.project, required this.projects, required this.timeZones, required this.capture, required this.files});

  /// The project, as Settings held it when the page was opened.
  final Project project;

  /// The projects, among them this one.
  final Projects projects;

  /// The zones a project may be in, which whoever manages it chooses among (redix-app #107).
  final TimeZones timeZones;

  /// The phone's files, which a project file and an archive are picked from (UC-071, UC-073).
  final PhoneFiles capture;

  /// How the project's tables and archive reach the phone, as a report's file does (UC-071, UC-073).
  final ReportFiles files;

  /// The screen's route.
  static const path = '/projects/:projectId/info';

  /// The route of the page of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/info';

  /// The project's name.
  static const nameKey = Key('projectInfo.name');

  /// The project's UUID, which someone types to ask to join it (redix-api #202 R4).
  static const projectIdKey = Key('projectInfo.projectId');

  /// The button that copies the UUID, shown to everyone in the project (D5).
  static const copyIdKey = Key('projectInfo.copyId');

  /// What More info shows under its title, which scrolls.
  static const bodyKey = Key('projectInfo.body');

  /// The choice in the name's ⋮ menu that renames the project (redix-app #102).
  static const renameKey = Key('projectInfo.rename');

  /// The ⋮ beside the project's name, holding Rename (redix-app #102: no pencil button).
  static const nameMenuKey = Key('projectInfo.nameMenu');

  /// The project's start date, and whether it is read-only.
  static const detailsKey = Key('projectInfo.details');

  /// The project's status.
  static const statusKey = Key('projectInfo.status');

  /// The heading of the units.
  static const unitsKey = Key('projectInfo.units');

  /// The button that adds a unit.
  static const addUnitKey = Key('projectInfo.addUnit');

  /// The line that says the project has no units.
  static const noUnitsKey = Key('projectInfo.noUnits');

  /// The row of the unit [id].
  static Key unitRowKey(String id) => Key('projectInfo.unitRow.$id');

  /// The name of the unit [id].
  static Key unitKey(String id) => Key('projectInfo.unit.$id');

  /// The menu of the unit [id].
  static Key unitMenuKey(String id) => Key('projectInfo.unitMenu.$id');

  /// Rename, in a unit's menu.
  static const renameUnitKey = Key('projectInfo.renameUnit');

  /// The heading of the description.
  static const descriptionHeadingKey = Key('projectInfo.descriptionHeading');

  /// The field the description is written in, gray for whoever may not describe the project (redix-api #208 R1).
  static const descriptionKey = Key('projectInfo.description');

  /// The button that keeps the description.
  static const saveDescriptionKey = Key('projectInfo.saveDescription');

  /// The button that closes the project.
  static const closeKey = Key('projectInfo.close');

  /// The line naming the project's time zone (redix-app #107).
  static const timeZoneKey = Key('projectInfo.timeZone');

  /// The menu of the time zone, its choice gray without editProject.
  static const timeZoneMenuKey = Key('projectInfo.timeZoneMenu');

  /// Change, in the time zone's menu.
  static const changeTimeZoneKey = Key('projectInfo.changeTimeZone');

  /// The sheet's list of the zones the API offers.
  static const timeZonesKey = Key('projectInfo.timeZones');

  /// The zone [name] in the sheet of zones.
  static Key timeZoneOptionKey(String name) => Key('projectInfo.timeZoneOption.$name');

  /// The line saying where the project's real estate is (redix-api #194).
  static const locationKey = Key('projectInfo.location');

  /// Open in maps: the project's map link, opened in the phone's maps app or browser.
  static const openLocationKey = Key('projectInfo.openLocation');

  /// No location yet, while the project has none.
  static const noLocationKey = Key('projectInfo.noLocation');

  /// «تفعيل البيع», gray without editProject, saying why when touched and held (redix-api #229 D4, #208 R1).
  static const sellsKey = Key('projectInfo.sells');

  /// The menu of the location, its choice gray without editProject.
  static const locationMenuKey = Key('projectInfo.locationMenu');

  /// Location, in the location's menu: asks for the map link.
  static const changeLocationKey = Key('projectInfo.changeLocation');

  /// «تصدير الجداول», for whoever holds «ملفات المشروع» (redix-api #193 R13).
  static const exportTablesKey = Key('projectInfo.exportTables');

  /// «استيراد ملف», for whoever holds «ملفات المشروع» (redix-api #132, #193 R13): gray in a finished project.
  static const importFileKey = Key('projectInfo.importFile');

  /// «أرشفة المشروع», for whoever holds «ملفات المشروع» (UC-073 D10).
  static const archiveKey = Key('projectInfo.archive');

  /// «استرجاع المشروع», for whoever holds «ملفات المشروع» (UC-073 D10): gray in a finished project.
  static const retrieveKey = Key('projectInfo.retrieve');

  @override
  State<ProjectInfoScreen> createState() => _ProjectInfoScreenState();
}

class _ProjectInfoScreenState extends State<ProjectInfoScreen> {
  late final _description = TextEditingController(text: widget.project.description);

  @override
  void initState() {
    super.initState();
    widget.timeZones.loadOnOpen();
  }

  void _askForTimeZone(Project project) {
    final words = Words.of(context);
    showPickerSheet<void>(
      context,
      (sheetContext) => ListView(
        key: ProjectInfoScreen.timeZonesKey,
        shrinkWrap: true,
        children: [
          for (final zone in widget.timeZones.all)
            ListTile(
              key: ProjectInfoScreen.timeZoneOptionKey(zone.name),
              title: Text(words.text(zone.wordKey), key: ProjectInfoScreen.timeZoneOptionKey(zone.name).title),
              trailing: Text(utcOffsetText(zone.utcOffsetMinutes), key: ProjectInfoScreen.timeZoneOptionKey(zone.name).trailing),
              selected: zone.name == project.timeZone,
              onTap: () {
                Navigator.pop(sheetContext);
                showRefusalOf(context, widget.projects.setTimeZone(project, zone.name));
              },
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _askToRename(Project project) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(title: words.projectsRename, label: words.projectsName, saveLabel: words.projectsSave, name: project.name, onSave: (name) => widget.projects.rename(project, name)),
    );
  }

  void _askForUnit(Project project) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(title: words.projectsAddUnit, label: words.projectsUnitName, saveLabel: words.projectsAddUnit, onSave: (name) => widget.projects.addUnit(project, name)),
    );
  }

  void _askToRenameUnit(Project project, Unit unit) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.projectsRenameUnit,
        label: words.projectsUnitName,
        saveLabel: words.projectsSave,
        name: unit.name,
        onSave: (name) => widget.projects.renameUnit(project, unit, name),
      ),
    );
  }

  void _askForLocation(Project project) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => OneFieldDialog(
        title: words.projectInfoLocation,
        label: words.projectInfoLocationLink,
        saveLabel: words.projectsSave,
        name: project.location,
        keyboardType: TextInputType.url,
        below: [Text(words.projectInfoLocationHint, key: ProjectInfoScreen.locationKey.subtitle, style: Theme.of(context).textTheme.bodySmall)],
        onSave: (link) => widget.projects.locate(project, link),
      ),
    );
  }

  Future<void> _saveDescription(Project project) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final refusal = await widget.projects.describe(project, _description.text);
    showMessage(messenger, words, refusal.isEmpty ? WordKey.projectInfoSaved : refusal);
  }

  void _askToClose(Project project) {
    final words = Words.of(context);
    showDialog<void>(
      context: context,
      builder: (_) => ConfirmDialog(
        destroys: true,
        title: words.projectsCloseQuestion,
        subject: project.name,
        explanation: words.projectsCloseExplain,
        confirmLabel: words.projectsClose,
        onConfirm: () => showRefusalOf(context, widget.projects.close(project)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(words.projectInfoTitle, key: ScreenTitle.titleKey)),
      body: ListenableBuilder(
        listenable: widget.projects,
        builder: (context, _) => _lines(context, words, theme),
      ),
    );
  }

  /// More info's lines, from the project as it now stands: its name, UUID, start date and status, time zone, location, sale, units, description,
  /// Close project and its file, each change gray without its permission.
  Widget _lines(BuildContext context, Words words, ThemeData theme) {
    final project = widget.projects.latest(widget.project);
    final editing = project.refusal(Permission.editProject, words);
    final startDate = '${words.projectsStartDate} ${formatDate(project.startDate)}';
    return ListView(
      key: ProjectInfoScreen.bodyKey,
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(project.name, key: ProjectInfoScreen.nameKey, style: theme.textTheme.titleLarge)),
            rowMenu(ProjectInfoScreen.nameMenuKey, [rowMenuItem(ProjectInfoScreen.renameKey, words.projectsRename, () => _askToRename(project), reason: editing)]),
          ],
        ),
        ProjectIdLine(project: project),
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowSpacing: 4,
          children: [
            Text(partsLine([startDate, if (project.isFinished) words.projectsReadOnly]), key: ProjectInfoScreen.detailsKey, style: theme.textTheme.bodySmall),
            projectStatusChip(context, project, ProjectInfoScreen.statusKey),
          ],
        ),
        TimeZoneLine(project: project, timeZones: widget.timeZones, reason: editing, onChange: () => _askForTimeZone(project)),
        LocationLine(project: project, reason: editing, onChange: () => _askForLocation(project)),
        SellsSwitch(project: project, projects: widget.projects, reason: editing),
        const Divider(height: AppGap.larger),
        UnitsSection(
          project: project,
          onAdd: () => _askForUnit(project),
          onRename: (unit) => _askToRenameUnit(project, unit),
          onRemove: (unit) => widget.projects.deleteUnit(project, unit),
        ),
        const Divider(height: AppGap.larger),
        DescriptionSection(description: _description, reason: editing, onSave: () => _saveDescription(widget.projects.latest(widget.project))),
        const Divider(height: AppGap.largest),
        reasonedButton(OutlinedButton.new, ProjectInfoScreen.closeKey, words.projectsClose, () => _askToClose(project), reason: project.refusal(Permission.closeProject, words), style: OutlinedButton.styleFrom(foregroundColor: AppColor.refusal.of(context))),
        const Divider(height: AppGap.largest),
        ProjectFileButtons(project: project, projects: widget.projects, capture: widget.capture, files: widget.files),
      ],
    );
  }
}

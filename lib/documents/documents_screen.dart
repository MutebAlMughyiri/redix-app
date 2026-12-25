// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/permission.dart';
import '../attachments/attachment_screen.dart';
import '../attachments/file_kind.dart';
import '../attachments/invoice_capture.dart';
import '../format/date_format.dart';
import '../projects/project.dart';
import '../reports/report_files.dart';
import '../ui/busy.dart';
import '../ui/api_list_body.dart';
import '../ui/part_keys.dart';
import '../ui/title_bar_add.dart';
import '../ui/screen_title.dart';
import '../ui/swipe_to_remove.dart';
import '../ui/messages.dart';
import '../words/words.dart';
import 'documents.dart';
import '../ui/act_once.dart';
import '../ui/list_search.dart';
import '../ui/search_scope.dart';
import '../ui/row_menu.dart';
import '../ui/search_icons.dart';
import '../words/word_fill.dart';
import '../format/parts_line.dart';
import 'document_dialog.dart';

/// A project's documents (UC-064): each group under its name, those in none first. Everyone opens them; whoever holds addDocuments keeps them and deleteDocuments removes them (redix-api #208 R3).
class DocumentsScreen extends StatefulWidget {
  /// The documents of [project], kept through [documents], with files chosen through [capture].
  const DocumentsScreen({super.key, required this.project, required this.documents, required this.capture, required this.files});

  /// The address of the screen.
  static const path = '/projects/:projectId/documents';

  /// The address of the documents of the project [projectId].
  static String pathOf(String projectId) => '/projects/$projectId/documents';

  /// The button that adds a document.
  static const addKey = Key('documents.add');

  /// The dialog's name field.
  static const nameKey = Key('documents.name');

  /// The dialog's group field.
  static const groupKey = Key('documents.group');

  /// The dialog's file button.
  static const fileKey = Key('documents.file');

  /// The document [id].
  static Key documentKey(String id) => Key('documents.document.$id');

  /// The heading of the group [group].
  static Key groupHeadingKey(String group) => Key('documents.groupHeading.$group');

  /// The button that keeps the file of the document [id] in the phone's Downloads (redix-api #102).
  static Key downloadKey(String id) => Key('documents.download.$id');

  /// The ⋮ of the document [id] (redix-api #208 R6).
  static Key menuKey(String id) => Key('documents.menu.$id');

  /// What the file field asks, or why the file was refused.
  static const fileHintKey = Key('documents.fileHint');

  /// The project.
  final Project project;

  /// Its documents.
  final Documents documents;

  /// The phone's files.
  final InvoiceCapture capture;

  /// The way a document's file reaches the phone's Downloads.
  final ReportFiles files;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  @override
  void initState() {
    super.initState();
    widget.documents.loadOnOpen();
  }

  Future<void> _download(Document document) async {
    final words = Words.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final said = await whileBusy(context, widget.files.handFile(AttachmentScreen.pathOf(widget.project.id, document.attachmentId), document.fileName, document.contentType, FileHandling.save));
    showMessage(messenger, words, said);
  }

  Widget _heading(String group) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: Text(group, key: DocumentsScreen.groupHeadingKey(group), style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _tile(Document document, Words words) => SwipeToRemove(
        rowKey: DocumentsScreen.documentKey(document.id),
        mayRemove: widget.project.mayChange(Permission.deleteDocuments),
        onRemove: () => widget.documents.remove(document),
        child: ListTile(
          key: DocumentsScreen.documentKey(document.id),
          leading: Icon(FileKind.of(document.contentType).icon, key: DocumentsScreen.documentKey(document.id).icon),
          title: Text(document.name, key: DocumentsScreen.documentKey(document.id).title),
          subtitle: Text(partsLine([document.fileName, formatDate(widget.project.clockOf(document.uploadedAt))]), key: DocumentsScreen.documentKey(document.id).subtitle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ActOnce(builder: (once) => IconButton(
                key: DocumentsScreen.downloadKey(document.id),
                tooltip: words.documentsDownload,
                icon: Icon(Icons.download_outlined, key: DocumentsScreen.downloadKey(document.id).icon),
                onPressed: once(() => _download(document)),
              )),
              rowMenu(DocumentsScreen.menuKey(document.id), [
                deleteMenuItem(context, DocumentsScreen.documentKey(document.id), document.name, () => widget.documents.remove(document), reason: widget.project.refusal(Permission.deleteDocuments, words)),
              ]),
            ],
          ),
          onTap: () => context.push(AttachmentScreen.pathOf(widget.project.id, document.attachmentId, fileName: document.fileName), extra: document.contentType),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return SearchScope(
      child: Scaffold(
        appBar: AppBar(
          title: ScreenTitle(words.documentsTitle, subject: widget.project.name),
          actions: [
            const SearchIcons(),
            TitleBarAdd(
              buttonKey: DocumentsScreen.addKey,
              tooltip: words.documentsAdd,
              onPressed: () => showDialog<void>(context: context, builder: (_) => DocumentDialog(documents: widget.documents, capture: widget.capture)),
              reason: widget.project.refusal(Permission.addDocuments, words),
            ),
          ],
        ),
        body: ApiListBody<Document>(
          list: widget.documents,
          emptyText: words.documentsNone,
          search: ListSearch(hint: words.commonSearchIn.fill([words.documentsTitle]), textOf: (document) => partsLine([document.name, document.group, document.fileName])),
          groupOf: (document) => document.group,
          headingOf: _heading,
          itemBuilder: (document) => _tile(document, words),
        ),
      ),
    );
  }
}

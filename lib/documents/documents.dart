// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api/api_object.dart';
import '../attachments/picked_file.dart';
import '../auth/session.dart';
import '../config/app_config.dart';
import '../config/limit.dart';
import '../format/date_format.dart';
import '../api/paged_list.dart';
import '../words/word_getters.g.dart';

/// A document kept for the project (UC-064): any file under a name, in a group when one was given.
class Document {
  /// A document as the API answers it.
  Document.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      group = json['group'] as String,
      attachmentId = json['attachmentId'] as String,
      fileName = json['fileName'] as String,
      contentType = json['contentType'] as String,
      uploadedAt = momentOf(json['uploadedAt'] as String);

  /// The document.
  final String id;

  /// What it is.
  final String name;

  /// The group it is listed under; empty for none.
  final String group;

  /// Its file.
  final String attachmentId;

  /// The file's name.
  final String fileName;

  /// What the file is.
  final String contentType;

  /// When it was kept.
  final DateTime uploadedAt;
}

/// The groups a project's documents are in, each once, in the list's order, whole: what Add document's group field offers (UC-064, redix-api #235 D4).
class DocumentGroups extends ApiObject<List<String>> {
  /// The groups of the project [projectId]'s documents, seen through [session].
  DocumentGroups(Session session, String projectId) : super(session, '/projects/$projectId/documents/groups', 'documents', _groupsOf, const []);

  static List<String> _groupsOf(Object? json) => (json! as List<dynamic>).cast<String>();
}

/// A project's documents, those in no group first, then each group (UC-064), and the way to keep and remove one. Each change returns an empty string once made, otherwise the word key of the refusal.
class Documents extends PagedList<Document> {
  /// The documents of the project [projectId], seen through [session].
  Documents(Session session, this.projectId)
    : groups = DocumentGroups(session, projectId),
      super(session, '/projects/$projectId/documents', 'documents', Document.fromJson, (document) => document.id);

  /// The project.
  final String projectId;

  /// The groups the project's documents are in, whole, while the documents are read a page at a time.
  final DocumentGroups groups;

  /// Keeps [file] as the document [name], in [group], or in none when that is empty. What the API's Add would refuse is refused here first, in its order (UC-064, redix-api
  /// #107 R2): a name empty once trimmed or longer than documentNameMaxLength, a group longer than documentGroupMaxLength, a file larger than fileLimitBytes.
  Future<String> add(PickedFile file, String name, String group) async {
    if (name.trim().isEmpty || config.isTooLong(name, Limit.documentName)) {
      return WordKey.documentsInvalidName;
    }
    if (config.isTooLong(group, Limit.documentGroup)) {
      return WordKey.documentsInvalidGroup;
    }
    if (config.isTooLargeAFile(file.bytes.length)) {
      return WordKey.documentsFileTooLarge;
    }
    return sendFile('/projects/$projectId/documents', file.name, file.bytes, fields: {'name': name, 'group': group});
  }

  /// Takes [document] off the list; its file stays kept.
  Future<String> remove(Document document) => deleteAt('/projects/$projectId/documents/${document.id}');
}

// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api_list.dart';
import '../auth/session.dart';
import '../naming.dart';
import '../words/words.dart';

/// What a project keeps by name, opening into rows of its own: a column set or a list (redix-api #193, R9, R11).
abstract class NamedRow {
  /// Its id.
  String get id;

  /// Its name, as it was typed.
  String get name;

  /// What its row says under its name, in [words].
  String lineIn(Words words);
}

/// The project's column sets or its lists, and the one way to add, rename and delete one. Each change returns an empty string once made, otherwise the word key of the
/// refusal.
abstract class NamedList<T extends NamedRow> extends ApiList<T> {
  /// The rows at the API [path], each made by [fromJson], seen through [session], whose words and keys start with [kind].
  NamedList(Session session, this.path, this.kind, T Function(Map<String, dynamic>) fromJson) : super(session, path, kind, fromJson);

  /// The API's address of the rows.
  final String path;

  /// What the words and keys of these rows start with.
  final String kind;

  /// Whether one is added with the choices it starts with, as a list is (redix-api #193, R53).
  bool get startsWithChoices => false;

  /// Adds one named [name], with [choices] where it starts with them, a name the naming rule refuses refused here first (redix-api #107 R2).
  Future<String> add(String name, [List<String> choices = const []]) async =>
      [name, ...choices].every(isNamed) ? await change(path, {'name': name, if (startsWithChoices) 'choices': choices}) : invalidName;

  /// The id of the one [add] added last.
  String get addedId => lastAnswer['id'] as String? ?? '';

  /// Names [row] [name].
  Future<String> rename(T row, String name) async => isNamed(name) ? await put('$path/${row.id}', {'name': name}) : invalidName;

  /// Deletes [row], which nothing may use.
  Future<String> delete(T row) => deleteAt('$path/${row.id}');

  /// The word key a name the naming rule refuses is refused with.
  String get invalidName => '$kind.invalidName';
}

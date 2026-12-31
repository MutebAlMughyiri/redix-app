// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/session.dart';
import '../format/date_format.dart';
import '../format/number_format.dart';
import '../format/parts_line.dart';
import '../words/word_fill.dart';
import '../words/words.dart';
import 'history_list.dart';
import '../projects/project.dart';
import 'history_action.dart';
import 'history_thing.dart';

/// One line of «سجل المشروع», as the API answers it.
class ProjectHistoryLine implements HistoryLine {
  /// The line the API describes in [json].
  ProjectHistoryLine.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      at = momentOf(json['at'] as String),
      by = json['by'] as String,
      action = HistoryAction.values.byName(json['action'] as String),
      thing = HistoryThing.values.byName(json['thing'] as String),
      name = json['name'] as String,
      about = json['about'] as String,
      nameWas = json['nameWas'] as String,
      from = json['from'] as String,
      to = json['to'] as String,
      amount = (json['amount'] as num).toDouble();

  /// Its History row, which the next page starts after.
  @override
  final int id;

  /// When it was done, in UTC.
  @override
  final DateTime at;

  /// Who did it.
  final String by;

  /// What was done.
  final HistoryAction action;

  /// What it was done to.
  final HistoryThing thing;

  /// The record's name; empty for one that has none, such as a transfer.
  final String name;

  /// What else the line names: an entry's description, a rejection's reason, the person a permission was given to; empty for nothing.
  final String about;

  /// The name before a rename; empty for none.
  final String nameWas;

  /// The account money left; empty for none.
  final String from;

  /// The account money reached; empty for none.
  final String to;

  /// The amount it moved or holds; 0 for none.
  final double amount;

  @override
  IconData get icon => action.icon;

  /// What it says, in [words]: what was done to what, and what else it names, a retrieved archive's moment on [project]'s clock.
  @override
  String textIn(Words words, Project project) => partsLine([
    [words.text(action.wordKey), words.text(thing.wordKey), thing.nameIn(words, name)].where((part) => part.isNotEmpty).join(' '),
    action == HistoryAction.retrieved && about.isNotEmpty ? formatMoment(project.clockOf(momentOf(about))) : about,
    if (nameWas.isNotEmpty) words.historyNameWas.fill([nameWas]),
    if (from.isNotEmpty) words.historyFromTo.fill([from, to]),
    if (amount != 0) formatMoney(amount),
  ]);

  /// Who did it, in [words].
  @override
  String whoIn(Words words) => by;
}

/// «سجل المشروع» of one project, newest first, a page at a time (redix-api #86): every kind or one, everyone's lines or one person's.
class ProjectHistory extends HistoryList<ProjectHistoryLine> {
  /// The history of the project [projectId], read through [session].
  ProjectHistory(Session session, String projectId) : super(session, '/projects/$projectId/history', 'area', ProjectHistoryLine.fromJson);
}

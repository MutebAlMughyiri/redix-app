// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/limit.dart';
import '../ui/act_once.dart';
import '../ui/app_gap.dart';
import '../ui/reasoned_button.dart';
import '../words/words.dart';
import 'project_info_screen.dart';

/// The project's description on More info, as a form: its heading, the field it is written in, for everyone to read, and Save, the field and Save gray for
/// whoever may not describe the project (redix-api #208 R1, R13).
class DescriptionSection extends StatelessWidget {
  /// The description typed into [description], kept through [onSave], the field and Save gray while [reason] says why.
  const DescriptionSection({super.key, required this.description, required this.reason, required this.onSave});

  /// What is typed, which the screen keeps, so reading the project again never replaces it (R14).
  final TextEditingController description;

  /// Why the signed-in user may not describe the project; empty while they may.
  final String reason;

  /// Keeps what is typed.
  final TapAction onSave;

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.projectInfoDescription, key: ProjectInfoScreen.descriptionHeadingKey, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppGap.small),
        TextField(
          key: ProjectInfoScreen.descriptionKey,
          controller: description,
          enabled: reason.isEmpty,
          minLines: 3,
          maxLines: 8,
          maxLength: config.fieldLengthOf(Limit.projectDescription),
          decoration: InputDecoration(hintText: words.projectInfoNoDescription, helperText: words.projectInfoDescriptionHint),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ActOnce(builder: (once) => reasonedButton(FilledButton.new, ProjectInfoScreen.saveDescriptionKey, words.projectInfoSave, once(onSave), reason: reason)),
        ),
      ],
    );
  }
}

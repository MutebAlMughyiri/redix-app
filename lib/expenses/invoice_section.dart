// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../auth/permission.dart';
import '../attachments/picked_file.dart';
import '../projects/project.dart';
import '../ui/app_gap.dart';
import '../words/words.dart';
import '../entries/add_entry_keys.dart';
import '../ui/part_keys.dart';
import '../ui/reasoned_button.dart';
import '../ui/app_color.dart';
import '../ui/refusal_text.dart';

/// The file of a new expense, its invoice or its receipt: its picture, and the ways to take it again or pick it from the phone's files. Its buttons stand gray, saying why, for whoever does not hold attachInvoices in [project] (redix-api #208 R1).
class InvoiceSection extends StatelessWidget {
  /// The section of [project] showing [file], or [emptyLabel] until there is one, with [message] saying why the last try gave none, calling [onCamera] and [onFiles].
  const InvoiceSection({super.key, required this.project, required this.file, required this.emptyLabel, required this.message, required this.onCamera, required this.onFiles, this.isReading = false});

  /// The project the file goes to.
  final Project project;

  /// The invoice chosen; none yet when empty.
  final PickedFile file;

  /// What the file is for, said until there is one.
  final String emptyLabel;

  /// The word key of why the last try gave no file; empty otherwise.
  final String message;

  /// Opens the camera.
  final VoidCallback onCamera;

  /// Opens the phone's files.
  final VoidCallback onFiles;

  /// True to show the file alone, with no way to take another, as an entry read only shows what it was filled with (redix-app #90); nothing when it has none.
  final bool isReading;

  Widget _preview(BuildContext context, Words words) {
    final theme = Theme.of(context);
    if (!file.isNone && !file.isPdf) {
      // Decoded no wider than the screen, not at the camera's size, for a preview a third of its width (redix-api #232).
      return Image.memory(file.bytes, key: AddEntryKeys.invoicePictureKey, fit: BoxFit.cover, cacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round());
    }
    return ColoredBox(
      color: AppColor.mutedSurface.of(context),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!file.isNone) ...[Icon(Icons.picture_as_pdf_outlined, key: AddEntryKeys.invoiceNameKey.icon), const SizedBox(height: AppGap.tiny)],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(file.isNone ? emptyLabel : file.name, key: AddEntryKeys.invoiceNameKey, style: theme.textTheme.bodySmall, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isReading && file.isNone) {
      return const SizedBox.shrink();
    }
    final words = Words.of(context);
    final attaching = project.refusal(Permission.attachInvoices, words);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(borderRadius: BorderRadius.circular(12), child: _preview(context, words)),
              ),
            ),
            const SizedBox(width: AppGap.medium),
            if (isReading)
              const Spacer(flex: 2)
            else
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    reasonedButton(OutlinedButton.new, AddEntryKeys.cameraKey, file.isNone ? words.attachmentsTakePhoto : words.attachmentsRetake, onCamera, reason: attaching),
                    const SizedBox(height: AppGap.small),
                    reasonedButton(OutlinedButton.new, AddEntryKeys.filesKey, words.attachmentsPickFile, onFiles, reason: attaching),
                  ],
                ),
              ),
          ],
        ),
        if (message.isNotEmpty) ...[
          const SizedBox(height: AppGap.small),
          refusalText(context, words.text(message), AddEntryKeys.invoiceMessageKey),
        ],
      ],
    );
  }
}

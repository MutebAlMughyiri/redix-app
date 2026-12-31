// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../api/api_object.dart';
import 'load_failure.dart';

/// What shows something the API owns: why it could not load with a way to try again, a spinner while its first answer is on its way, or what
/// [builder] draws from it.
class ApiObjectBody<T> extends StatelessWidget {
  /// The body showing [object] through [builder].
  const ApiObjectBody({super.key, required this.object, required this.builder});

  /// The spinner while the first answer is on its way.
  static const loadingKey = Key('apiObject.loading');

  /// What this shows.
  final ApiObject<T> object;

  /// Draws it.
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: object,
    builder: (context, _) {
      if (object.message.isNotEmpty) {
        return LoadFailure(message: object.message, onRetry: object.load);
      }
      if (object.waitsForItsFirstAnswer) {
        return const Center(child: CircularProgressIndicator(key: loadingKey));
      }
      return builder(object.value);
    },
  );
}

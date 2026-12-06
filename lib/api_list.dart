// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/foundation.dart';

import 'api_object.dart';
import 'auth/session.dart';

/// A list the API owns, as it last answered, and the way to change it.
abstract class ApiList<T> extends ApiObject<List<T>> {
  /// The list at the API [path], made from JSON by [fromJson], whose word keys start with [wordPrefix].
  ApiList(Session session, String path, String wordPrefix, T Function(Map<String, dynamic>) fromJson)
    : super(session, path, wordPrefix, (json) => [for (final item in json! as List<dynamic>) fromJson(item as Map<String, dynamic>)], <T>[]);

  /// Every item, in the order the API gives.
  List<T> get all => value;

  /// Adds the page the API [pagePath] answers after the items shown, for a list read a page at a time (redix-app #89). Returns an empty string once added, otherwise
  /// the word key saying it could not be read; what is shown stays. A page that arrives once the list reads elsewhere, as a new search makes it, is dropped.
  @protected
  Future<String> loadMore(String pagePath) async {
    final readFrom = pointedAt;
    try {
      final page = await readAt(pagePath);
      if (pointedAt == readFrom) {
        show([...all, ...page]);
      }
      return '';
    } on Exception catch (error) {
      debugPrint('$pagePath not read: $error');
      return loadFailedKey;
    }
  }
}

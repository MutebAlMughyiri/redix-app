// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api.dart';
import 'word_getters.g.dart';
import '../config/app_config.dart';

/// The words of the language in use, fetched from the API. The app's code names a word by its key; [WordGetters] gives one typed getter per key.
class Words with WordGetters {
  /// Words with these values, keyed by word key.
  Words(this._values);

  final Map<String, String> _values;

  /// The languages the app supports, Arabic first so it is the fallback for any other phone language.
  static const languages = ['ar', 'en'];

  static const _languageNames = {'ar': WordKey.myAccountArabic, 'en': WordKey.myAccountEnglish};
  static const _keptKey = 'words';

  /// True when the phone has no words yet: a first start without a network.
  bool get isEmpty => _values.isEmpty;

  /// The words of the language the screen is shown in.
  static Words of(BuildContext context) => Localizations.of<Words>(context, Words)!;

  @override
  String text(String key) => _values[key] ?? key;

  /// The name of [language], one of [languages], in the language in use.
  String languageName(String language) => text(_languageNames[language] ?? language);

  /// The words of [language]. Kept words show at once and are refreshed in the background, calling [onRefreshed] when what arrived differs from what is shown, so the app loads
  /// them at once rather than at the next start; another language is fetched first and replaces the kept one, since the phone keeps one language only. Empty when there is no
  /// network and nothing kept.
  static Future<Words> load(String language, {VoidCallback onRefreshed = _unchanged}) async {
    final preferences = await SharedPreferences.getInstance();
    final kept = _kept(preferences);
    final fetch = _fetch(preferences, language, kept.language == language ? kept.etag : '');
    if (kept.language == language) {
      unawaited(
        fetch.then((stored) {
          if (stored && !mapEquals(_kept(preferences).words, kept.words)) {
            onRefreshed();
          }
        }),
      );
      return Words(kept.words);
    }
    await fetch;
    final fetched = _kept(preferences);
    return Words(fetched.language == language ? fetched.words : {});
  }

  static void _unchanged() {}

  static ({String language, String etag, Map<String, String> words}) _kept(SharedPreferences preferences) {
    final kept = jsonDecode(preferences.getString(_keptKey) ?? '{"language": "", "etag": "", "words": {}}') as Map<String, dynamic>;
    return (language: kept['language'] as String, etag: kept['etag'] as String, words: Map<String, String>.from(kept['words'] as Map));
  }

  /// Fetches the words of [language] unless they are still [etag], and keeps them; true when new words were kept, so an unchanged answer
  /// (304) is not read again to be compared (redix-api #160 A11).
  static Future<bool> _fetch(SharedPreferences preferences, String language, String etag) async {
    try {
      final response = await timed(apiClient.get(
        apiUri('/translations/$language'),
        headers: {if (etag.isNotEmpty) 'If-None-Match': etag},
      ));
      if (response.statusCode == 200) {
        final kept = {'language': language, 'etag': response.headers['etag'] ?? '', 'words': jsonOf(response)};
        return await preferences.setString(_keptKey, jsonEncode(kept));
      }
    } on Exception catch (error) {
      debugPrint('Words for $language not fetched: $error');
    }
    return false;
  }
}

/// Loads [Words] through Flutter's localization, so a change of language loads that language's words.
class WordsDelegate extends LocalizationsDelegate<Words> {
  /// A delegate for this [attempt]; a new attempt reloads the words, which is how the no-network screen retries, and [onRefreshed] asks for one when newer words arrive.
  /// [onLoaded] hears each set of words once loaded.
  const WordsDelegate(this.attempt, {required this.onRefreshed, required this.onLoaded});

  /// Counts the retries; a different value makes Flutter load the words again.
  final int attempt;

  /// Called when words fetched in the background differ from those shown, so the app makes a new attempt and shows them at once.
  final VoidCallback onRefreshed;

  /// Called with the language and its words each time they load, at start, at a change of language and at a retry, for what shows them outside the app: the icon's menu and the
  /// home-screen widget (redix-app #86 R5).
  final void Function(String language, Words words) onLoaded;

  @override
  bool isSupported(Locale locale) => Words.languages.contains(locale.languageCode);

  @override
  Future<Words> load(Locale locale) async {
    final words = await Words.load(locale.languageCode, onRefreshed: onRefreshed);
    onLoaded(locale.languageCode, words);
    return words;
  }

  @override
  bool shouldReload(WordsDelegate old) => old.attempt != attempt;
}

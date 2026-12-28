# REDIX app

@../redix-api/CLAUDE.md

The mobile app of REDIX (Real Estate Development Intelligence): Flutter for Android, iPhone and Huawei, in Arabic and English. The API is the `redix-api` repo. The line above imports redix-api's CLAUDE.md, which holds the rules both repos share, so it needs both repos cloned side by side. This file holds only the app's.

- **Words:** every word the app shows comes from the API through `Words.of(context)`; the code holds only word keys, never values, and no string is typed into a widget. The languages are `Words.languages`. `lib/words/word_getters.g.dart` comes only from `tool/sync_translations.dart`, never from a hand edit.
- **Before writing any code in redix-app:** read `docs/ARCHITECTURE.md`.
- **Flutter as its documentation shows it:** a `LocalizationsDelegate` for words, Material widgets themed from one seed color, `Key`s to find widgets, `flutter_test` and Patrol. Never draw, subclass or wrap a widget to make it do what it does not support. `flutter analyze` stays at zero issues, and `dart format` is never run on the repo's files.
- **Owners:** colors come only from `AppColor` (`lib/ui/app_color.dart`), named for what they are for. A platform widget or package is used only through the app's owner of it, which `docs/ARCHITECTURE.md`'s Platform owners table lists.
- **Sizes:** a box takes a part of `MediaQuery.sizeOf(context)` or lets `Expanded`, `Flexible`, `AspectRatio` or `FractionallySizedBox` size it, and nothing holding words has a fixed height. Text takes `Theme.of(context).textTheme`, never a `fontSize:` number.
- **Keys:** every element a user sees or acts on has a `Key` constant on its own screen, and so does every label, icon, title, card and message: a part through `PartKeys`, a SnackBar through `messageKeyOf`. Tests find by those keys, never by text, by type or by position.
- **Structure:** one folder per feature under `lib/`, its Patrol cases mirroring it under `patrol_test/` and its widget tests under `test/`. One class to a file: a screen's card, row and dialogs are files of their own.
- **Absent values:** an answer's absent field is read through `AnswerFields` in `api.dart`, and a route's absent part through `part` and `query` in `main.dart`, never `?? ''` at the reader.
- **On the member:** behavior that depends on which member a value is is a const field or a function value in the enum's constructor (`column.holds.accepts(typed)`). A switch stays only where its arms need a screen's own state, and names every member, with no `_`, so a new member fails the build.
- **Guide:** every screen has a user guide page, `docs/guide/<screen>.md`, in English and Arabic, whose picture its Patrol test takes. A change a user can see changes its guide page in the same commit, its pictures retaken by the Patrol run and copied by `tool/update_guide_images.dart`. A use case page lists its screens with every element's `Key` and the API calls behind them.
- **Tests on the phone:** every rule has a Patrol case that runs it in the real app on the phone. A shared part (a widget, list, card or owner that more than one screen uses) has widget tests of its own, so the fast suite catches its break.
- **The phone:** build and install with `adb install -r`, and the owner tests by hand until he says ok. Never `adb shell monkey`, and never touch the phone's rotation. Before handing a change over, raise the phone's text size to its largest and picture the smallest phone REDIX supports.

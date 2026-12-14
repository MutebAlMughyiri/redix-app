---
name: redix-code-standard
description: How REDIX app code is written - best practice of Flutter, simple, clean and well structured, no customizations or workarounds, and only what the business (the BRS and the use case) asks. Read before writing or changing any code in this repo.
---

# REDIX code standard (app)

> "Our code must be best practice, simple, clean and structured well. No customizations or workarounds, as we follow the business." — the owner, 1 November 2026

## Follow the business

- The BRS and the use case issue (`UC-NNN`) say what the code does. Build exactly that: no extra feature, and no rule bent to make the code easier.
- Every rule the use case lists has a Patrol test that runs it in the real app on an emulator, and the test name states the rule. No new widget test: unit tests stay out of development code (the owner, 7 Dec 2026). The widget tests already in `test/` stay as they are and still run.
- When the business is unclear, or two rules disagree, stop. It becomes an open question in the BRS, never a guess in code.

## Best practice of the platform, no customizations

- Use what Flutter already provides, the way its documentation shows it: a `LocalizationsDelegate` for words (`Words.of(context)`), Material widgets themed from one seed color, `Key`s to find widgets, `flutter_test` and Patrol for tests.
- Never draw, subclass or wrap a widget to make it do what it does not support, and never work around the platform. If Flutter cannot do what the use case needs, say so before writing code.
- Keep packages current. `flutter analyze` stays at zero issues: a lint is fixed, never ignored.

## Simple and clean

- The smallest code that does the job: no dead code, no speculative helper, no comment that repeats the code.
- Every shared thing has one owner. Words come only from the API through `Words.of(context)`: the code holds a word's key, never its value, and no string is typed into a widget. The supported languages are `Words.languages`.
- Colors come only from `AppColor` (`lib/ui/app_color.dart`), named for what they are for: no screen reads the theme's color scheme, names a Material color or types one, and a new color is a new `AppColor` (the owner, 9 Nov 2026).
- Every element a user sees or acts on has a `Key`, declared as a constant on its own screen (`HomeScreen.titleKey`), and so does every label, icon, title, subtitle, card and message: a part inside a keyed element takes the element's key and its part (`HomeScreen.accountsKey(id).label`, from `PartKeys`), a SnackBar its word (`messageKeyOf`). Tests find elements by those keys, never by typed text, by type or by position (`.at(n)`, `.first`, `.last`) (the owner, 7 Nov 2026).
- Names come from the translations glossary (issue "Translations: English terms and their Arabic"). Its "In code" column is the Dart name.
- No null where a value can stand in: an empty value of its own type, not `?` and a check at every reader.
- Behaviour that depends on which member a value is lives on the member (redix-api #156): a const field or a function value in the enum's constructor (`column.holds.accepts(typed)`), never a switch at the caller. A switch stays only where its arms need a screen's own state, and then names every member, with no `_`, so a new member fails the build. An answer's absent field is read through `AnswerFields` in `api.dart` (`text`, `count`, `flag`, `list`), and a route's absent part through `part` and `query` in `main.dart`, never `?? ''` at the reader.

## Documented

- Every public class and member has a `///` doc comment saying what it is for, in one or two sentences, never how it does it. The lint `public_member_api_docs` makes a missing one an analyzer issue, and `flutter analyze` stays at zero.
- A use case is done only when `docs/use-cases/UC-NNN-<name>.md` exists: its purpose, who may use it, its screens with every element's `Key`, the API calls behind it, and each rule with the code that enforces it and the test that proves it. It is listed in `docs/README.md`.
- Every screen has a user guide page, `docs/guide/<screen>.md`, in English and Arabic, whose picture is taken by its Patrol test (`$.takeNativeScreenshot('<screen>')`) and copied by `tool/update_guide_images.dart`.
- A decision goes into `docs/decisions.md`; a change to the structure goes into `docs/ARCHITECTURE.md`.

## Structured well

- One folder per feature under `lib/` (for example `lib/words/`). Patrol tests mirror it under `patrol_test/`; `test/` holds only the widget tests written before 7 Dec 2026.
- One class to a file: a screen's card, row and dialogs are files of their own, and each class has one job.
- What a second feature needs moves to one owner (`ApiList`, `lib/ui/`), never a second copy.
- The generated `lib/words/word_getters.g.dart` comes only from `tool/sync_translations.dart` and is never edited by hand.

## The skills that hold each part in detail

Brought from the Testin project on 12 November 2026; read the one a change touches.

| Skill | Holds |
| --- | --- |
| `a-class-does-one-job` | A class or file does one job, and its name says which |
| `names-say-the-business` | Every name is the glossary's word, in full |
| `code-cites-its-rule` | The doc comment names its rule; the use case page and the guide change in the same commit |
| `use-what-the-platform-has` | Flutter's widget first, through the app's owner of it; the owners table |
| `size-by-screen-and-font` | A size is a part of the screen or follows the phone's text size |
| `redix-review` | The seven questions and the checks before a commit |
| `redix-story` (in redix-api) | The issue format, labels and milestone, for both repos |

[Documentation](../README.md) › UC-010

# UC-010: Pick, switch and set the default project

**What it is for:** after sign-in, choosing a project, seeing it, and managing it by your role in it (FR-36, FR-37).
**Who uses it:** everyone signed in.
**Issue:** redix-app #29; the API side is redix-api #28.

## Where a person lands

Decided at app start and at sign-in, and nowhere else:

| State | Lands on |
| --- | --- |
| A default, still with access: a default always opens directly (the owner, 8 Nov 2026) | That project's home |
| Anything else | The list |

## Screens

The list, `ProjectsScreen` at `/`:

| Element | `Key` | Does |
| --- | --- | --- |
| Choose a project | `ProjectsScreen.titleKey` | The heading |
| A project's card | `ProjectsScreen.cardKey(id)` | Opens its home; one the user was made inactive in shows gray and disabled, `ProjectsScreen.detailsKey(id)` saying «حسابك غير مفعّل في هذا المشروع.», with no star, and does not open (redix-api #126 D2) |
| Its star | `ProjectsScreen.starKey(id)` | Makes it the default, saying so in a message (`messageKeyOf('projects.defaultSet')`), or clears it |
| Settings | `ProjectsScreen.sharedSettingsKey` | Opens Settings |
| Register new project | `ProjectsScreen.newProjectKey` | Opens the form (UC-066) |

Settings, `SharedSettingsScreen`, has **Default project** (`SharedSettingsScreen.defaultProjectKey`), which opens `DefaultProjectSheet`:

| Element | `Key` | Does |
| --- | --- | --- |
| Title, what the tick does | `DefaultProjectSheet.titleKey`, `hintKey` | |
| A project's tick | `DefaultProjectSheet.optionKey(id)`, `.title` | Every project the user may open (`Project.mayOpen`): approved, and not one he was made inactive in (redix-api #126 D2); the default is ticked. Ticking makes it the default and says so; ticking another moves it; unticking clears it |

The star and the tick change the default through one owner, `toggleDefaultProject`.

Settings has **«بريدي»** (`SharedSettingsScreen.myEmailKey`, `.title`, `.subtitle` the email the session says), the person's own email (redix-api #127, AC-56.1). Tapping it opens two steps, each a `ChangeDialog`:

| Element | `Key` | Does |
| --- | --- | --- |
| The new address | `SharedSettingsScreen.myEmailFieldKey` | Starts from the email; «أرسل الرمز» (`ChangeDialog.saveKey`) sends a code to it in the phone's language (`POST /me/email`) |
| The sentence | `SharedSettingsScreen.myEmailSentToKey` | «أدخل الرمز المرسل إلى {0}.» with the new address |
| Its time | `SharedSettingsScreen.myEmailTimerKey` | Counts the code's minutes down from when the dialog opened, «تنتهي صلاحية الرمز بعد 1:59», as sign-in's does (`CodeCountdown`); once they are out it says «انتهت صلاحية الرمز. أرسل رمزًا آخر.» in the error's style and «حفظ» is gray (redix-api findings row 508) |
| Code | `SharedSettingsScreen.myEmailCodeKey` | «حفظ» (`ChangeDialog.saveKey`) makes the address the email (`POST /me/email/confirm`), then the session is renewed and «بريدي» shows it; until then the old one holds |
| Message | `ChangeDialog.messageKey` | Why a step was refused, keeping what was typed |

Settings has **Number of rows** (`SharedSettingsScreen.numberOfRowsKey`, `.title`, `.subtitle` the number the session says), how many rows each of the person's lists reads at a time, in the app and on the web (the owner, 30 Dec 2026, redix-api #235 R8 to R11). Tapping it opens `NumberOfRowsDialog`, a `ChangeDialog`:

| Element | `Key` | Does |
| --- | --- | --- |
| The number | `SharedSettingsScreen.numberOfRowsFieldKey` | Starts from the number the session says, 10 for a new user; «حفظ» (`ChangeDialog.saveKey`) keeps it (`PUT /me/number-of-rows`), then the session is renewed and the row shows it, 50 for any larger; every list opens at it, and one that shows meanwhile is read again at it ([UC-070](UC-070-timeouts.md)) |
| Message | `ChangeDialog.messageKey` | `users.invalidNumberOfRows` for what is no whole number above zero, refused before it is sent, or why the API refused it, keeping what was typed |

The home, `HomeScreen` at `/projects/:projectId`, shows the project's card; its Settings hold Users (`seeUsers`) and More info, where Add unit (`addUnits`) and Close project (`closeProject`) are (UC-006). Settings has **Switch project** (`SharedSettingsScreen.switchProjectKey`), which goes to the list; a project chosen there opens a home of its own, its entries and summary read for it, never the last project's home kept with another name (`HomeScreen` is keyed by its project in `entries/entry_routes.dart`; the owner, 31 Dec 2026).

The button beside Settings, `HomeScreen.collapseKey`, hides the conclusion (`SummaryCard`) and the project's buttons (`ProjectSettingsCard`) completely, and shows them again. The phone keeps it as `summary_projectSetting_state`, 1 expanded and 0 collapsed, through `LocalConfig`.

## Rules and where they live

| Rule | Test |
| --- | --- |
| Sign-in shows the list | `projects_test.dart` |
| redix-app #91 R1, R2: the button beside Settings hides the summary completely, and shows it again | `collapsed_home_test.dart` |
| R4: the project's buttons hide with it | `collapsed_home_test.dart` |
| R5: the icon says what the next tap does: `unfold_less` while everything shows, `unfold_more` while collapsed | `collapsed_home_test.dart` |
| R6, R9: the phone keeps how it was left through a restart and a sign-out | `collapsed_home_test.dart` |
| R7: custody, the entries and Add entry stay | `collapsed_home_test.dart` |
| R8: it is kept as `summary_projectSetting_state`, 0 collapsed and 1 expanded; a key not found starts expanded and is set to 1 | `collapsed_home_test.dart` |
| R10: a collapsed home hides them from the first frame | `collapsed_home_test.dart` |
| A card opens its home, and back returns to the list | `home_test.dart` |
| The buttons follow the role in the open project (AC-36.2) | `home_test.dart` |
| The list has no change buttons | `projects_test.dart` |
| AC-37.1: the star makes a project the default and a message says so; it moves and clears the default; a refusal says why | `projects_test.dart` |
| Default project in Settings lists every project the user may open with a tick, none waiting, rejected or one he was made inactive in; ticking sets and moves the default and says so, unticking clears it, a refusal says why | `shared_settings_test.dart` |
| AC-37.1: a default opens directly at sign-in and at start | `home_test.dart` |
| A project gone while open returns to the list | `home_test.dart` |
| redix-api #126 D2: a project the user was made inactive in shows gray and disabled, saying so under its name, with no star, and does not open; one he is active in beside it opens | `projects_test.dart` |
| redix-api #126 R4: made inactive in the open project, the project list replaces its screens at the next renewal; still active, the home stays | `home_test.dart` |
| redix-api #235 R8, R11: Settings names it Number of rows and shows 10, the number a new user starts with, which the dialog starts from | `number_of_rows_test.dart` |
| redix-api #235 R9: a number typed in Arabic digits is sent in Western digits, kept on the server, and Settings shows it | `number_of_rows_test.dart` |
| redix-api #235 R10: a number above 50 is sent as typed and kept as 50, which Settings then shows | `number_of_rows_test.dart` |
| redix-api #235 R10, #107 R2: what is no whole number above zero is refused in the dialog with the API's word, and nothing is sent; one the API refuses stays in the dialog with its word | `number_of_rows_test.dart` |
| redix-app #105, redix-api #235 R9, R11: the home shows the newest entries as many as the person's number of rows, 10 for a new user, and a number kept meanwhile shows on coming back, read once | `newest_entries_test.dart`, Patrol `home/newest_entries_test.dart`, `home/api_calls_test.dart` |
| Switch project reaches the list | `shared_settings_test.dart` |
| The owner, 31 Dec 2026: a project chosen from Switch project opens its own home with its own entries; one with none shows its empty line, none of the last project's entries | `home_test.dart`; Patrol `projects/default_project_test.dart` |
| redix-api #127 AC-56.1: «بريدي» shows the session's email; a new address is sent a code in the phone's language, its sentence names it, the code makes it the email and «بريدي» shows it; until then the old one stays | `SharedSettingsScreen`, `MyEmailDialog`, `MyEmailCodeDialog`, `MySettings.askEmailCode`, `MySettings.confirmEmail` | `my_email_test.dart`; `patrol_test/settings/shared_settings_screen_test.dart` |
| redix-api #107 R2, R8: an address that cannot be one is refused before a code is asked, and a code that is not the API's `codeDigits` digits before it is sent, spending none of its tries; a code in Arabic digits is sent in Western digits | `MySettings.askEmailCode`, `MySettings.confirmEmail`, `email_code.dart` | `my_email_test.dart`: redix-api #107 R2 |
| redix-api findings row 508: the code that confirms a new email counts its minutes down, and once they are out says it has expired and «حفظ» grays | `MyEmailCodeDialog`, `CodeCountdown`, `ChangeDialog.canSave` | `patrol_test/settings/shared_settings_screen_test.dart` |
| redix-api #127: a wrong code stays in its dialog saying so; an address another account holds is refused in the first step, and no code is asked; asking too often says so | `MyEmailDialog`, `MyEmailCodeDialog` | `my_email_test.dart`; `patrol_test/settings/shared_settings_screen_test.dart` |
| In the real app on CI, against the real API | `patrol_test/projects/project_list_test.dart`, `patrol_test/projects/default_project_test.dart`, `patrol_test/home/collapse_home_test.dart` |

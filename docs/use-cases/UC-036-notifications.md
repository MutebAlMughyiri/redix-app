[Documentation](../README.md) › [Use cases](../README.md) › UC-036

# UC-036: See what you were told

**Purpose:** a bell on the project list and the project's home counts what was not seen, and opens the list. Tapping one opens what it is about. While REDIX is closed, the same notification reaches the phone as a push, and tapping it does what its row does (redix-app #52).

**Who uses it:** everyone signed in.

| Tapping | Opens |
| --- | --- |
| An entry that waits | The inbox of its project |
| A decision on your entry | The project's entries, with that entry's actions open |
| A decision on your project | The project list, which says why |
| A project registered, told to the admin (UC-066, the owner, 28 Dec 2026) | Registered projects |
| An approved entry of yours removed (the owner, 28 Dec 2026) | The project's home, the entry read no more |
| Your permissions changed by a manager (the owner, 28 Dec 2026) | My permissions |
| Your removal from a project (the owner, 28 Dec 2026) | The project list, even while the phone still holds the project |

## Pushed to the phone (redix-app #52)

`Pushes` asks Firebase first, then Huawei Push Kit, for what reaches this phone, and keeps the first answer on the session with `PUT /me/push`, in the app's language. It asks once someone is signed in, at each start, and keeps it again when the language changes. A phone with neither service, or a build without their keys, gets no push and the app goes on; the iPhone waits for REDIX's Apple team. `lib/push/push_service.dart` alone imports Google's and Huawei's packages.

| A build's setting | What it is |
| --- | --- |
| `FIREBASE_APP`, `FIREBASE_KEY`, `FIREBASE_PROJECT` | The environment's Firebase app id, the project's API key and the project's id; with no key, Firebase is not asked |
| `HUAWEI_APP` | The environment's Huawei app id, which the Android manifest carries too; empty, Push Kit is not asked |

Test builds get them from CI's secrets; `config/` holds none, so a build on the PC is pushed nothing unless they are passed with `--dart-define`.

| Rule | Code | Test |
| --- | --- | --- |
| The bell counts what was not seen, a count the API answers on its own, so it reads no notification (redix-api #235 D7) | `Notifications.unread`, `NotificationsBell` | `the bell counts what was not seen` |
| Coming back to the screen, the bell counts what was told meanwhile, read again after the session's renewal (the owner, 28 Dec 2026) | `Notifications`, `ApiObject.readAgainOnRenewal` | `UC-036: coming back to the screen, the bell counts what was told meanwhile (the owner, 28 Dec 2026)`, `UC-036: going behind another app leaves the count as it was, until the app comes back` |
| The list says what happened and where, in the phone's language | `NotificationsScreen` | `the list says what happened, in which project, in the words of the phone` |
| The bell and the list hold what every project of the person's told them, whichever project is open, and each row names its own project, never the open one (the owner, 31 Dec 2026) | `Notifications`, `NotificationsBell`, `NotificationsScreen` | `UC-036, the owner 31 Dec 2026: with one project open, the bell counts what another of the person's projects told them, and the list names that project, not the open one`, in the widget tests and in Patrol |
| A notification about an entry names the entry by its number, never its amount (the owner, 28 Dec 2026) | `NotificationsScreen._textOf`, `NotificationRow.entryNumber` | `UC-036: a notification about an entry names the entry by its number (the owner, 28 Dec 2026)`, `UC-036: a notification about no entry names no number` |
| AC-20.1: tapping a decision opens the entry, and marks it seen | `NotificationOpening.open`, `EntryLinkScreen` | `AC-20.1: tapping a decision opens the entry, and marks it seen` |
| Tapping what waits opens the inbox | `NotificationOpening.open` | `tapping what waits for a decision opens the inbox` |
| Tapping a decided project goes to the project list | `NotificationOpening.open` | `tapping a decided project goes to the project list, which says why` |
| UC-066: tapping a project registered opens Registered projects | `NotificationOpening.open` | `UC-066: tapping a project registered opens Registered projects, where the admin decides it` |
| Tapping an approved entry removed opens the project's home; permissions changed My permissions; a removal the project list (the owner, 28 Dec 2026) | `NotificationOpening.open`, `NotificationKind.opens`, `NotificationKind.isAboutProject` | `UC-036: tapping an approved entry removed opens the project's Home, the entry read no more`, `UC-036: tapping permissions a manager changed opens My permissions`, `UC-036: tapping a removal from a project goes to the project list, though the phone still holds the project` |
| R2: what reaches the phone is kept on its session once signed in, through the service the phone has | `Pushes`, `PushService` | Patrol: `R2: the phone's token is kept on its session once signed in, through the service the phone has` |
| R3: tapping a push opens what its row in the bell opens | `Pushes`, `NotificationOpening.open` | Patrol: `R3: tapping a push opens what its row in the bell opens` |
| R4: with the app closed, tapping opens the app and then that screen, after sign-in when the session has ended | `Pushes` | Patrol: `R4: the push that opens the app opens its screen`, `R4: tapped while signed out, it opens its screen after sign-in` |
| R12: pushes come in the app's language | `Pushes.speak` | Patrol: `R12: the token is sent again when Settings changes the language` |
| R13: with the app open, a push raises the bell's count and shows no banner | `Pushes` | Patrol: `R13: a push that arrives while the app is open raises the bell's count` |
| R14: Android 13 and later ask for permission to notify once, after the first sign-in; refusing changes nothing else | `GooglePush.register` | By hand on the emulator with made-up keys, 16 Dec 2026: asked once, refused, not asked at the next start |
| R15: the status-bar icon is the logo in one color | `drawable/ic_notification.xml` | On a phone, with the services' keys |
| redix-api #235 R1, R5: the notifications come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry; the search and the filters ask the API, which keeps the rows of every page | `PagedList`, `NextPageOnScroll`, `NextPageRow` | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the notifications |
| redix-api #235 D7: the bell counts the API's own count of what was not seen, past the first page, and reads no notification for it | `Notifications.unread`, `Counts` | `test/ui/paged_lists_test.dart`: redix-api #235 D7: the bell counts; the bell reads no notification |

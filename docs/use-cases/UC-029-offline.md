[Documentation](../README.md) › [Use cases](../README.md#use-cases) › UC-029

# UC-029: Record entries without a network

**Purpose:** keep working on a site with no coverage. An entry saved without a network waits on the phone and goes by itself when the network returns.

**Who uses it:** whoever enters expenses in the project.

## What the phone keeps

| What | Where | For how long |
| --- | --- | --- |
| Every list the app read, by its address (`ApiRequests.get`) | `copies` in `FolderStore`, the app's private folder | Until sign-out, or until a different person signs in over a locked session, because the next user must not see it (redix-api #232 R5) |
| Every list an entry needs, at opening a project (`ProjectSync`, `GET /projects/{id}/sync`) | The same | The same |
| Entries waiting, and their files (`Outbox`) | `outbox`, `outbox-files` | Until they land. They survive a sign-out and go only with whoever entered them |

Android's backup of the app's data is off, so none of this leaves the phone that way.

## Screens

| Element | Key |
| --- | --- |
| The line on the home saying how many wait | `HomeScreen.waitingKey` |
| A row on **Waiting to sync** | `WaitingScreen.rowKey` |
| Where it stands | `WaitingScreen.stateKey` |
| Send again, for a refused entry | `WaitingScreen.sendAgainKey` |
| A waiting entry's swipe, which forgets it once confirmed in its row (redix-api #119) (redix-api #102) | `WaitingScreen.rowKey(id).swipe` |
| Nothing waits | `WaitingScreen.emptyKey` |
| The line over every screen while the API cannot be reached (redix-app #93) | `NoConnectionLine.lineKey` |
| A search on the API that waits for the network, over the rows it showed (redix-app #93) | `ApiListBody.needsNetworkKey` |

## Rules

| Rule | Code | Test |
| --- | --- | --- |
| AC-16.1: five expenses with photos go within a minute of the network returning | `Outbox.tryEvery`, `Outbox.send` | `add_entry_test.dart`: AC-16.1 |
| NFR-07: with no network an expense is kept on the phone and the screen says so, and a list read once answers from what was kept | `Outbox`, `ApiRequests.get` | `add_entry_test.dart`, `offline_test.dart`: NFR-07 |
| AC-16.3: an upload cut after its file went keeps the file's id, and the entry lands once | `Outbox._sendOne`, with the API's UC-029 | `add_entry_test.dart`: AC-16.3 |
| Without a network an entry is kept, whatever its table, and the person is told | `EntryRecording.record`, `EntryRecording._keep` | `add_entry_test.dart`: without a network the expense is kept; `one_entry_test.dart`: R8, D12 |
| A list read once answers with no network | `ApiRequests.get` | `offline_test.dart`: a list read once |
| redix-api findings row 403 (the owner, 24 Nov 2026): only a screen's own read is kept - its query asking nothing but how many and the first page - never a search, so the phone keeps the size of the project; a search with no network says it needs the network over the rows it showed (redix-app #93 R9), while Add entry keeps working offline for whoever may add entries, its every read a screen's own | `KeptCopies.keepsCopyOf` | `offline_test.dart`: redix-api findings row 403 |
| redix-api #126: a copy an earlier version kept in a shape this one no longer reads answers as nothing kept, a list, its next page or an entry opened to change alike, saying it could not be read, and the next read comes from the API; a field of another type and a name an enum does not hold alike; a copy in today's shape still answers | `madeFrom` in `lib/api/api.dart`, which `ApiObject.readAt` (`load`, `ApiList.more`) and `EntryRecording.read` all read through | `offline_test.dart`: a project list an earlier version kept; a project list kept with a status this version does not know; a project list kept in the shape this version reads; `transfers_history_test.dart`: a next page an earlier version kept; a next page kept in the shape this version reads; `entries_test.dart`: an entry an earlier version kept; an entry kept on the phone in the shape this version reads |
| redix-app #93 R5, R7: from a request that got no answer until the next that gets one, one line over every screen says «بدون شبكة», with the time of the oldest copy shown since: «بدون شبكة — آخر تحديث: …» | `Connection`, `NoConnectionLine` | `offline_entries_test.dart`: redix-app #93 R5, R6, R7 |
| redix-app #93 R10: a refusal or a server error is an answer, so no line; any answer hides it | `ApiRequests._answerTo`, `Connection.answered` | `offline_entries_test.dart`: redix-app #93 R10 |
| The owner, 29 Dec 2026: a failure asks to check the network only while its request got no answer at all; once the server answered, a read, a change, a sign-in or a file it answered in a way that could not be read says «common.answerNotRead», and an expense is not kept on the phone to go again, since the API may hold it already | `Connection.whyFailed`, `ApiObject.loadFailedKey`, `ApiObject._send`, `Session`, `Attachments`, `EntryRecording.record` | `connection_test.dart`; `project_history_test.dart`, `add_entry_test.dart`: the owner, 29 Dec 2026 |
| redix-app #93 R9: a search on the API with no connection keeps the rows it showed and says «البحث يحتاج الشبكة» | `ApiListBody`, `ApiObject.cannotReachApi` | `offline_entries_test.dart`: redix-app #93 R9 |
| redix-app #93 R4: from a cold start with no network, a purchase and a contractor payment go on tables never opened online, from what the sync kept | `ProjectSync`, `Outbox` | `offline_entries_test.dart`: redix-app #93 R4 |
| Signing out forgets what was kept of the lists | `Session._end` | `offline_test.dart`: signing out forgets |
| redix-api #232 R5, R8: a different person signing in on the phone forgets what the one before kept of the lists; the same person keeps it | `Session.openFrom` | `offline_test.dart`: redix-api #232 R5, R8 (both) |
| Opening a project keeps every list the sync answers | `ProjectSync.refresh` | `offline_test.dart`: opening a project keeps |
| What someone else entered neither shows nor goes | `Outbox.of`, `Outbox.send` | `offline_test.dart`: what someone else entered |
| What waits survives a sign-out | `Outbox` | `offline_test.dart`: what waits survives |
| An entry the API refuses waits for its author, and is not tried again | `Outbox._refuse` | `offline_test.dart`: an entry the API refuses |
| A server that could not answer leaves it waiting | `Outbox._sendOne` | `offline_test.dart`: an answer the server could not give |
| An entry forgotten, or replaced by a later edit, while its file uploads is not sent; one still waiting goes with its file (findings row 687, redix-api #232 R2, R9) | `Outbox._sendOne` | `offline_test.dart`: redix-api #232 R2, R9 |
| A kept change carries the entry's last change as it was read, and goes again with it after an answer that was lost; the API answers it as kept when the first had landed, and the entry leaves what waits (redix-api UC-033, the owner, 28 Dec 2026) | `SavedEntry.lastChange`, `AddEntryForm.body`, `Outbox._sendOne` | `offline_test.dart`: a change whose answer was lost; `saved_entry_test.dart` |
| A kept change the API refuses because the entry changed since (`entryChangedSince`), or because this build is older than the last change (`appTooOld`), says that reason on its row, not that it was refused alone (the owner, 28 Dec 2026) | `WaitingScreen._row` | `offline_test.dart`: a kept change the API refuses as entryChangedSince, as appTooOld |
| A typed search looks in what was kept, whichever way the name is spelled | `SupplierSearch._findInKeptCopy` | `offline_test.dart`: with no network a typed search |
| Findings row 417: a new entry kept with no network goes with the moment it was typed, by the server's clock as the phone knows it, and «وقت الإدخال» says that moment; one sent as it was typed carries none, the API entering it when it arrives; a kept change carries none, since it never moves when its entry was entered | `EntryRecording._keptBody` | `add_entry_test.dart`: findings row 417 |

## In the real app

`patrol_test/offline/offline_entries_test.dart` runs this code on CI's Android emulator with its link to the API cut. The folder store is tested on a real folder; the widget tests use a store in memory.

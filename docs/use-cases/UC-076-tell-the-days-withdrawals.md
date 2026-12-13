[Documentation](../README.md) › UC-076

# UC-076: Tell the day's withdrawals

**What it is for:** catching an entry someone forgot: at the time each person chose, the bell tells them of the day's withdrawals in each of their projects, and tapping it opens the entries entered that day.
**Who uses it:** everyone in a project, on at midnight by default; each turns it off or chooses its time in Shared settings. The rules and the minute loop are the API's: redix-api's UC-076.
**Issue:** redix-api #121 "A daily notice of the day's withdrawals, to catch a forgotten entry".

## Screens

| Screen | `Key` | Does |
| --- | --- | --- |
| Shared settings | `SharedSettingsScreen.dailyNoticeKey` | «تنبيه سحوبات اليوم», «00:00 يوميًا» or «متوقف» under it, opening its dialog (R6) |
| The day's notice dialog | `SharedSettingsScreen.dailyNoticeExplainKey`, `dailyNoticeOnKey`, `dailyNoticeAtKey`, `ChangeDialog.saveKey` | What it is for, on or off, and the time, chosen on the phone's clock; `PUT /me/daily-notice` keeps them |
| Notifications | `NotificationsScreen.rowKey(id)` | «سحوبات اليوم جاهزة لمراجعتك» and the project; tapping opens Entries at `EntriesScreen.enteredOnPathOf(projectId, day)` (R5) |
| Entries' filters | `EntriesScreen.enteredOnKey` | «تاريخ الإدخال», a second period beside the entry's own date, sent as `enteredFrom` and `enteredTo` (R7) |

## Rules and where they are proven

| Rule | Test |
| --- | --- |
| R5: a day's notice opens Entries on the expense kinds entered that day, the filter icon filled and «تاريخ الإدخال» saying the day | `patrol_test/notifications/day_withdrawals_test.dart`: UC-076 R5 |
| R6: the setting set in Shared settings is kept, its line saying «متوقف» once turned off | `patrol_test/notifications/day_withdrawals_test.dart`: UC-076 R6 |

A day's notice opens Entries through its address, `?enteredOn=yyyy-MM-dd`, which `EntryFilter(enteredOn:)` turns into the day and the expense kinds (`EntryKind.isExpense`), so the bell row and the screen share one search. The setting is `DailyNotice`, read as Shared settings opens.

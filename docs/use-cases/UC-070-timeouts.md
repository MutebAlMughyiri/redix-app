[Documentation](../README.md) › UC-070

# UC-070: Request timeouts from a config table

**What it is for:** giving up on a request that gets no answer after a time the API decides, so the phone says there is no connection instead of waiting for ever; a file gets its own, longer time.
**Who uses it:** nobody chooses it: the app reads the values at start, before anyone signs in.
**Issue:** redix-api #94.

## What happens

At start the app reads `GET /config`, which answers without a session, and keeps the values for the next start. `AppConfig` owns them: `requestTimeout` for any request, `fileTimeout` for a file sent or read (an invoice, a document, a report's file). Every request goes through `timed()`, which gives up after its time. Until the values were ever read, a request waits as long as the phone lets it.

The same answer carries the fixed limits the API's checks hold to, so the app checks a field against the API's own number before it sends (redix-api #107 R8): each a `Limit` - `entryDescription`, `name`, `transferNotes`, a person's `personName`, `mobile`, `email`, `roleName`, `permissionReason`, a project's `projectDescription` and `projectReason`, `approvalReason`, `contractNotes`, `vatNumber`, `documentName`, `documentGroup` and `columnValue` - which `AppConfig.isTooLong` answers for the screen that checks it, and `AppConfig.fieldLengthOf` for a field's `maxLength`; `codeDigits`, which `AppConfig.isCodeShaped` answers; and the configuration value `fileLimitBytes`, which `AppConfig.isTooLargeAFile` answers for a document. Until it was ever read no description is refused here, and the API answers.

## API calls

| Call | When |
| --- | --- |
| `GET /config` | At every start; without a network the kept values stay |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| The values the API answers are taken, and kept for the next start | `AppConfig` | `app_config_test.dart`: UC-070: the values the API answers are taken |
| Without a network the kept values stay | `AppConfig` | `app_config_test.dart`: UC-070: without a network the kept values stay |
| A request with no answer is given up after its time, a file after its own | `timed`, `AppConfig.requestTimeout`, `fileTimeout` | `app_config_test.dart`: UC-070: a request with no answer is given up after its time |
| Before the config was ever read a request waits as long as the phone lets it | `AppConfig` | `app_config_test.dart`: UC-070: before the config was ever read |
| A page of a history or of a paged list is full by the person's number of rows, which the session says, after which the next page reads as they scroll; signed out it is 0 and no page counts as full (redix-api #97 row 6, #212 R7, #235 R9) | `MySettings.numberOfRows`, `HistoryList.lastPageFull`, `PagedList.lastPageFull` | `transfers_history_test.dart`: redix-api #97 row 6, `paged_lists_test.dart` |
| A list open while the person's number of rows changes, in Settings, on the web or on another phone, is read again once from its first page at the new number, as soon as the session is renewed, so it scrolls on to its last row; a next page on its way meanwhile is dropped, and none is asked while the list is read (redix-app #122 R10, redix-api #235 R9, findings row 735) | `ApiObject.readAgainOnNumberOfRows`, `ApiList.more` | `paged_lists_test.dart`, `transfers_history_test.dart`: findings row 735, Patrol `suppliers/suppliers_test.dart` |
| A list of entries asks the API's `pageMost` at most: one read past it comes back to the most, and the older entries left out read from the home's Show more, or as the person scrolls to the end of the Entries screen (redix-api #212 R6, R8, #235 R5; the owner, 31 Dec 2026) | `AppConfig.pageMost` | Patrol `home/newest_entries_test.dart`: redix-api #212 R8 |
| A build below the instance's `appMinimumBuild` opens only the update screen; offline the minimum last read holds; nothing kept on the phone is lost (redix-app #129 R1, R3, R5 to R7) | `AppConfig.mustUpdate`, the router's redirect, `UpdateScreen` | Patrol `update/force_update_test.dart` |
| Update opens, outside the app, REDIX's page in the store the phone updates from, each store's link read under its own key, `Stores__AppStore`, `Stores__GooglePlay` or `Stores__AppGallery`: an iPhone the App Store, an Android phone AppGallery when Huawei's store installed it and Google Play otherwise, an app installed by hand among them. The API raises `appMinimumBuild` only once all three are set, so Update always has its link (redix-app #139 R1, R2, R4, R5) | `Store.of`, `Store.ofThisPhone`, `AppConfig.linkTo`, `UpdateScreen` | Patrol `update/force_update_test.dart`: redix-app #139 R1, R2 and R2, R5 |
| A text is too long past the API's limit, read under the limit's key and counted as the API counts it, in characters once trimmed; never before it is read (redix-api #107 R8) | `Limit`, `AppConfig.isTooLong` | `app_config_test.dart`: redix-api #107 R8 |

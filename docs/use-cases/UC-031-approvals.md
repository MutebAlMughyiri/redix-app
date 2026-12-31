[Documentation](../README.md) › [Use cases](../README.md#use-cases) › UC-031, UC-032

# UC-031 and UC-032: Review what waits, and approve or reject it

**Purpose:** Finance sees what waits for a decision, oldest first, with its file, and approves one, approves many, or rejects saying why.

**Who uses it:** whoever holds `approveEntries`, from **Waiting for approval** on the project's home. A finished project shows what waits, with no decision.

| Element | Key |
| --- | --- |
| The way in, on the home | `HomeScreen.approvalsKey` |
| The filters | `ApprovalsScreen.allKey`, `purchasesKey`, `contractorPaymentsKey` |
| An entry's card, and its details line led by «قيد 312» (redix-api #128) | `ApprovalsScreen.cardKey`, `detailsKey` |
| Its selection, Approve, Reject and file | `ApprovalsScreen.selectKey`, `approveKey`, `rejectKey`, `fileKey` |
| Why it could not be approved, in the message bar, since the entry may have left the list (findings row 691) | `messageKeyOf(<the refusal's word key>)` |
| Show everything waiting, when a shared link opened one entry (redix-app #83) | `ApprovalsScreen.showAllKey` |
| Select all, ticking every row read so far (redix-api #235 D7) | `ApprovalsScreen.selectAllKey` |
| Approve selected | `ApprovalsScreen.approveSelectedKey` |
| The rejection's quick reasons, reason, send and refusal | `ApprovalsScreen.quickReasonKey`, `ReasonSheet.reasonKey`, `sendKey`, `messageKey` |
| A file: picture, any other file, or failure | `AttachmentScreen.pictureKey`, zoomed in `zoomKey`; `openFileKey`, `failedKey` |

| Rule | Code | Test |
| --- | --- | --- |
| Only whoever decides entries has a way in | `ProjectSettingsCard`, `project.may` | `approvals_test.dart`: only whoever decides |
| AC-18.1: what waits shows what Finance needs, in the API's order | `ApprovalDetails.build` | `approvals_test.dart`: AC-18.1: what waits |
| AC-54.4 (redix-api #128): each row's details line starts with its entry's own «قيد 312», as the entry card's does, then an older bill's number and the date | `ApprovalDetails.build`, `PendingApproval.numberIn`, `EntryRow.numberOf` | `approvals_test.dart`: redix-api #128, AC-54.4, two tests |
| AC-18.1: a picture opens to zoom into | `AttachmentScreen` | `approvals_test.dart`: AC-18.1: a picture |
| A PDF goes to the phone by its own name, and an unreadable file says so | `AttachmentScreen`, `PendingApproval.fileName` | `approvals_test.dart`: a PDF is handed to the phone by its own name |
| A file that is not a picture, a PDF included, goes to the phone through `PhoneFiles.shareFile` by its own name; an entry's file, whose name the app is not given, goes as invoice.pdf | `AttachmentScreen`, the attachment route | `documents_test.dart`: UC-064: a PDF is handed to the phone by its own name too |
| A filter shows one kind, kept by the API (redix-api #235 D7) | `Approvals.filter` | `approvals_test.dart`: a filter shows |
| Each filter counts what it keeps, the counts the API's own read (redix-api #235 D7), and one that keeps nothing says nothing waits rather than showing a blank page | `Approvals.counts`, `ApiListBody` | `approvals_test.dart`: each filter counts what it keeps |
| Approving one sends it, and it leaves | `Approvals.approve` | `approvals_test.dart`: approving one |
| Approve selected sends what was ticked | `_ApprovalsScreenState._approve` | `approvals_test.dart`: Approve selected |
| AC-19.2: what could not be approved says why, in the message bar (findings row 691) | `Approvals.approve`, `ApprovalsScreen._approve` | `approvals_test.dart`: AC-19.2 |
| AC-19.1, redix-api #107 R2, R4: rejecting needs a reason, one empty (`approvals.reasonRequired`) or past the API's `approvalReasonMaxLength` (`approvals.invalidReason`) refused on the sheet before anything is sent, one word for each, as the API answers them | `Approvals.reject`, `refusalOfReason` | `approvals_test.dart`: AC-19.1 |
| A quick reason fills the field, and rejecting closes | `RejectSheet` | `approvals_test.dart`: a quick reason |
| A finished project offers no decision | `ApprovalsScreen` | `approvals_test.dart`: a finished project |
| redix-app #83 R7, D7: for whoever decides entries, a shared link of one waiting opens Approvals on it alone, with Approve and Reject, everything waiting one tap away and the project's home behind | `EntryLinkScreen`, `ApprovalsScreen.focusEntryId` | `entry_share_test.dart`: R7, D7 |
| redix-api #235 R1, R5: what waits for approval come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry; the search and the filters ask the API, which keeps the rows of every page | `PagedList`, `NextPageOnScroll`, `NextPageRow` | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: what waits for approval |
| redix-api #235 D7: Select all ticks every row read so far, and Approve selected after it sends no row of a page not read | `ApprovalsScreen._selectAll` | `test/ui/paged_lists_test.dart`: redix-api #235 D7: Select all ticks; Approve selected after Select all |

A contract's document opens the same way, from its dialog.

## In the real app

`patrol_test/approvals/what_waits_test.dart`, `approve_entries_test.dart` and `reject_entries_test.dart` run this screen on CI's Android emulators against the real API. A PDF is handed to the phone's own share sheet by its name, and a double tap on Approve sends one approval.

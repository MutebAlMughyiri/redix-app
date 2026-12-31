[Documentation](../README.md) › UC-009

# UC-009: Follow what the user may do

**What it is for:** showing each person every control in each project, each working when its permission is held and gray, saying which permission it needs, when it is not (redix-api #208 "Every control shown, gray without its permission, and a permission for every feature").

**Who uses it:** everyone. Whoever holds `grantPermissions` ticks each person's permissions.
**Issue:** redix-app #75; the API side is redix-api #27 and #208, whose UC-009 lists every permission.

## What it does

| Where | Shows | When |
| --- | --- | --- |
| Projects | Only the projects with access, each with the person's roles | Always |
| Projects | Register new project | Always |
| A project's card | Every button, four to a page, each working; gray, its reason in its tooltip, never hidden, without its permission | The project says the button's permission, Reports `seeReports`, المصروفات `seeExpenses`, الإيرادات `seeRevenue`, Users `seeUsers` and so on (redix-api #208 R1, D14) |
| Reports | Issue, working; gray without it | The project says `generateReports` and is active (redix-api #131) |
| Every report, and a contract's menu | PDF, Excel and Print, working; gray without it | The project says `generateReports` (redix-api #131) |
| Contracts | A contract's card opens its own table | The project says `seeContractReports` (redix-api #131, #208 R3) |
| More info | Rename, Add unit, a unit's Rename and Delete, the description's field and Save, Close project, and the project file's four buttons, each always drawn | Each works with its own permission while the project is active (`editProject`, `addUnits`, `editUnits`, `deleteUnits`, `closeProject`, `exportProjectFile`, `importProjectFile`, `archiveProject`, `retrieveProject`) |
| Every list's ⋮ | Every choice, gray with its reason underneath | The choice's own permission, and an active project (redix-api #208 R12) |
| A screen opened by its address, from a link or a notice | Only why: the permission it needs (`RefusedScreen.reasonKey`) | The project lacks the screen's permission (redix-api #208 D15) |
| Settings | Switch project, the default project, the language and the account | Always |
| Settings | Registered projects, working; gray, saying why, without it | The session says `approveProjects` |
| A project's Users | New user, Add an existing user; a menu on each row | Always, on this screen |
| A person's permissions, the new-user form | A tick for each permission, under its group's heading, sixteen groups (redix-api #208 R15); the form starts with the seven every member holds ticked (R5); a tick beyond those gray without `grantPermissions`, the tables gray without `tickTables`, the role name gray without `nameRoles` (D20) | Always, on these screens |
| A person's permissions, the new-user form | «الجداول»: each category folded, each item ticking its tables at once, half-ticked while some are, each table ticked while the person sees it (redix-api #106 D8) | Always, on these screens |
| صلاحياتي | «الجداول التي تراها», read only (redix-api #106 D9) | Always |
| VAT statement | Its Excel gray for someone who does not see every table, as the API refuses it | The project's `unseenTables` is not empty (redix-api #106 R12) |

`Permission` lists the API's permissions, each with its word and its group; a name the app does not know reads as nothing (redix-api #208 R14), so a permission the API adds is held by no control until the app names it.

## Rules and where they are proven

| Rule | Test |
| --- | --- |
| Anyone signed in can register a project | `projects_test.dart` |
| redix-api #208 R1, D14: every control is drawn; without its permission it stands gray, saying why, and works once it is held | `permission_gates_test.dart`, `project_settings_test.dart`, Patrol `buttons_test.dart` |
| redix-api #208 R1, R3: More info's controls work with their own permissions and stand gray, saying why, without them | `project_info_test.dart`, `permission_gates_test.dart` |
| redix-api #208 D15: a screen opened by its address without its permission shows only why; with it, the screen opens as it is | Patrol `buttons_test.dart`: redix-api #208 D15, two cases; `notifications_test.dart`: redix-api #208 R9, D31, the same page reached from a notification |
| redix-api #208 R1, R4: a person holding none of the seven every member holds finds Accounts, Suppliers, Contracts and Documents gray and the summary saying it needs «يرى الملخص»; Project history, Permission requests and Join requests stand gray without theirs | Patrol `buttons_test.dart`: redix-api #208 R1, R4; redix-api #208 R1 |
| redix-api #208 R1, R6, R12: a member who may open Approvals, Users, Payment methods or Documents but holds nothing more finds every control there gray: Approve, Reject and the history; New user and a person's Edit and Disable; Add and a method's Rename and Disable; Add and a document's Delete | Patrol `approve_entries_test.dart`, `change_user_test.dart`, `payment_methods_test.dart`, `documents_test.dart`: redix-api #208 R1 |
| redix-api #208 R1, R6: someone who sees the permission requests but holds neither approving nor rejecting finds Approve and Reject gray | Patrol `permission_requests_test.dart`: redix-api #208 R1, R6 |
| redix-api #208 R1, R6: the author of a draft who holds neither `sendEntries` nor `deleteEntries` finds إرسال and حذف gray on the opened entry | Patrol `open_and_change_test.dart`: redix-api #208 R1, R6 |
| redix-api #208 R1, R6: without `attachInvoices` a purchase's camera and file buttons stand gray on Add entry | Patrol `add_purchase_test.dart`: redix-api #208 R1, R6 |
| redix-api #208 R1, R3: without `seeItemReports` an item's row on المصروفات or الإيرادات stands gray, saying it needs that permission | Patrol `revenue_and_expenses_test.dart`: redix-api #208 R1, R3 |
| redix-api #208 R1, R6: someone who edits contracts but holds neither `disableContracts` nor `attachContractDocuments` finds Disable in a contract's ⋮ and Add document in its dialog gray; without `editUnits` and `deleteUnits` a unit's ⋮ holds Rename and Delete gray | Patrol `contracts_test.dart`, `more_info_test.dart`: redix-api #208 R1, R6 |
| redix-api #208 R5: the new-user form ticks the seven every member holds | `new_user_test.dart`: redix-api #208 R5; Patrol `new_user_test.dart`: redix-api #208 R5, D20 |
| redix-api #208 R15: the form holds the project's permissions under sixteen group headings | Patrol `new_user_test.dart`: redix-api #208 R15 |
| redix-api #208 R15: the ticks of each feature sit under its group's name | `user_permissions_test.dart`: redix-api #208 R15 |
| redix-api #208 D20: without `grantPermissions` only the seven every-member ticks work, without `tickTables` the tables stand gray, without `nameRoles` the role name | `permission_gates_test.dart`; Patrol `join_project_test.dart`, `new_user_test.dart`: redix-api #208 D20 |
| A project shows under its name what the signed-in user may do in it | `projects_test.dart` |
| Settings shows Registered projects gray, saying why, without `approveProjects` (redix-api #208 R1) | `shared_settings_test.dart`, `account_test.dart` |
| A project's Users lists only its people | `users_test.dart` |
| Every permission a project can give is ticked one by one, at once (redix-api #89) | `user_permissions_test.dart` |
| A refusal shows its word, and nothing changes | `user_permissions_test.dart` |
| redix-api #131: a report's button without its permission shows gray, never hidden, and works once it is held | `permission_gates_test.dart`, `project_settings_test.dart`, `report_files_test.dart`, `patrol_test/home/buttons_test.dart`, `patrol_test/reports/periodic_report_test.dart` |
| Each permission in the real app on CI, against the real API | `patrol_test/users/user_permissions_test.dart`, `patrol_test/users/my_permissions_test.dart` |
| redix-api #106 R5, D8: every table is ticked until unticked, each category folded under «الجداول» | `table_ticks_test.dart` |
| redix-api #106 R4: unticking a table sends it and half-ticks its item; ticking it again sends it back | `table_ticks_test.dart` |
| redix-api #106 D8: an item's tick unticks all its tables at once | `table_ticks_test.dart` |
| redix-api #106 R3: a new person is added with the tables the form left unticked | `table_ticks_test.dart` |
| redix-api #106 D9: صلاحياتي shows the tables one sees, read only | `table_ticks_test.dart` |
| Findings row 498: someone who sees only some tables opens Reports with `seeReports`, and reads the whole periodic report | `users/table_sight_test.dart` |
| redix-api #106 in the real app: a manager unticks a table and its entry leaves the person's القيود; صلاحياتي shows what one sees | `patrol_test/users/table_sight_test.dart` |
| redix-api #235 R1, R5: the permission requests come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the permission requests |

[Documentation](../README.md) › UC-075

# UC-075: Join a project by its UUID

**What it is for:** someone not yet in a project asks to join it by typing or pasting its UUID, and whoever holds approveJoinRequests or rejectJoinRequests decides, ticking what they will hold.
**Who uses it:** anyone signed in asks; whoever holds `seeJoinRequests` in the project reads them, `approveJoinRequests` lets one in and `rejectJoinRequests` turns one away (redix-api #208 R3); everyone in a project copies its UUID from More info.
**Issue:** redix-api #202 "Access an existing project: a person asks to join it by its UUID, the request waits for approval, and More info copies the UUID".

## Screens

| Screen | `Key` | Does |
| --- | --- | --- |
| Projects | `ProjectsScreen.joinKey`, beside `newProjectKey` | Opens Access existing project (R3) |
| Access existing project, at `/projects/join` | `JoinProjectScreen.projectIdKey`, `hintKey`, `sendKey`, `messageKey` | The UUID, where to find it, and why it was refused |
| Projects, under the list | `ProjectsScreen.joinRequestKey(id)`, `withdrawKey(id)`, `dismissKey(id)` | Each request waiting, or rejected with its reason, over the UUID typed and no project's name (D4) |
| Home, Project settings | `HomeScreen.joinRequestsKey(id)` | With `seeJoinRequests`: opens Join requests (D3, G7); gray, saying why, without it (redix-api #208 R1) |
| Join requests, at `/projects/:projectId/join-requests` | `JoinRequestsScreen.rowKey(id)`, `approveKey(id)`, `rejectKey(id)` | Each request waiting, oldest first, who asks and when (R13) |
| A join request, at `/projects/:projectId/join-requests/:requestId` | `JoinRequestScreen.personKey`, `roleNameKey`, `permissionKey(permission)`, `approveKey`, `rejectKey` | New user's role name and ticks, «يرى المشروع» always (D2, G2) |
| More info | `ProjectInfoScreen.projectIdKey`, `copyIdKey` | The UUID, and Copy UUID for everyone in the project (R4, D5) |

## Rules and where they are proven

| Rule | Test |
| --- | --- |
| R1, R3, R16: Access existing project stands beside Register new project; a UUID out of shape is refused on the form before anything is sent (`isProjectId`), and the API checks it again | `patrol_test/join_requests/join_project_test.dart`: R1, R3, R8, R16 |
| R8, D4: a waiting request shows on the person's list with the UUID they typed and no project's name, until approved | `patrol_test/join_requests/join_project_test.dart`: R1, R3, R8, R16 |
| R7, D3, G7, redix-api #208 R1: «طلبات الانضمام» works on the home's Project settings only for whoever holds `seeJoinRequests`, gray for anyone else | `patrol_test/join_requests/join_project_test.dart`: R7, D3, G7 |
| R6, D2, G2: approving ticks what the person holds as New user does, one widget drawing both (`HoldingTicks`) | `patrol_test/join_requests/join_project_test.dart`: R6, D2, G2, R8 |
| R8: approved, the project takes the request's place on the person's list | `patrol_test/join_requests/join_project_test.dart`: R6, D2, G2, R8 |
| D4: a rejection's reason shows on the person's row until Dismiss; Withdraw takes a waiting request back | `patrol_test/join_requests/join_project_test.dart`: D4 |
| R4, R9, D5: More info shows the UUID and copies it, for anyone in the project | `patrol_test/join_requests/join_project_test.dart`: R4, R9, D5 |
| G6: a rejection's notification names no project and opens the project list; a request opens Join requests, an approval the project's home | `NotificationKind.opens`, `NotificationKind.outside` |
| redix-api #208 D32, R1: someone who sees the join requests but holds neither approving nor rejecting finds Approve and Reject gray | `patrol_test/join_requests/join_project_test.dart`: redix-api #208 D32 |
| redix-api #208 D20: approving without `grantPermissions` or `nameRoles` leaves the seven every member holds tickable and grays every tick past them and the role name | `patrol_test/join_requests/join_project_test.dart`: redix-api #208 D20 |
| redix-api #235 R1, R5: the join requests come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the join requests |

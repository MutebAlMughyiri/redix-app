[Documentation](../README.md) › UC-007

# UC-007: Manage users

**What it is for:** adding the people who use the app by their email, correcting them, and making them inactive in a project (FR-02).
**Who uses it:** project managers, from a project's card (BR-29).
**Issue:** redix-app #27; the API side is redix-api #25, and redix-api #190 for the email alone: no username, no password, no reset.

## Screens

[Users](../guide/users.md), `UsersScreen` at `/projects/:projectId/users`, opened from the home of a project (`HomeScreen.usersKey(id)`):

| Element | `Key` | Does |
| --- | --- | --- |
| New user | `UsersScreen.newUserKey` | Opens the new user form |
| A user's row | `UsersScreen.rowKey(id)` | One user; active users first, by name |
| Name | `UsersScreen.nameKey(id)` | Their name, muted while inactive in this project |
| Details | `UsersScreen.detailsKey(id)` | Their email, what they are called in this project, and their mobile |
| Permissions | `UsersScreen.permissionsLineKey(id)` | How many permissions they hold in this project (UC-008) |
| Disabled | `UsersScreen.statusKey(id)` | «معطّل», the badge of a person inactive in this project (redix-api #126 D1) |
| The row's menu | `UsersScreen.menuKey(id)` | Edit, Permissions (`UsersScreen.permissionsKey`, UC-008), and Disable or Enable |
| Edit | `UsersScreen.editKey` | Opens the Edit dialog: `editNameKey`, `editRoleNameKey`, `editMobileKey`, `editEmailKey` (redix-api #127) |
| Save, Cancel | `ChangeDialog.saveKey`, `ChangeDialog.cancelKey` | Save sends the change, once while it is sent; Cancel closes the dialog unchanged |
| Message | `ChangeDialog.messageKey` | One line saying why it was refused, keeping what was typed |
| Disable | `UsersScreen.disableKey` | Asks first in a `ConfirmDialog`: `ConfirmDialog.titleKey`, `subjectKey` (the person's name), `explanationKey`, `confirmKey`, `cancelKey` |
| Enable | `UsersScreen.enableKey` | Enables, with no question |

A refused Disable or Enable says why in the bar (`messageKeyOf(wordKey)`).

The list's empty, loading and could-not-load states are `ApiListBody`'s, shared with Projects.

New user, `NewUserScreen` at `/projects/:projectId/users/new`:

| Element | `Key` | Does |
| --- | --- | --- |
| Email | `NewUserScreen.emailKey` | The one field required: one address, where the person's sign-in codes go (redix-api #190 D11). An email an account holds adds that person, under their own name |
| Name | `NewUserScreen.nameKey` | Up to 100 characters; shows on their entries; left empty, their email stands for it (D12) |
| What they are called in this project | `NewUserScreen.roleNameKey` | May be empty (UC-008) |
| Mobile | `NewUserScreen.mobileKey` | Up to 20 characters; may be empty; belongs to one account (redix-api #190 R17) |
| Permissions | `NewUserScreen.permissionsHeadingKey`, `NewUserScreen.permissionKey(permission)` | What the person may do in this project, See the project always ticked (UC-008) |
| Add user | `NewUserScreen.submitKey` | Sends everything; disabled while waiting |
| Message | `NewUserScreen.messageKey` | One line saying why it was refused |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{projectId}/users` | Opening Users, Try again, and after every answer to a change |
| `POST /projects/{projectId}/users` | Add user |
| `PUT /users/{userId}` | Saving Edit, when the name, the mobile or the email changed |
| `PUT /projects/{projectId}/users/{userId}/role-name` | Saving Edit, when what they are called in this project changed |
| `POST /projects/{projectId}/users/{userId}/disable`, `/enable` | Disable, once confirmed; Enable. Each answers the user, and is for this project alone (redix-api #126 D1) |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| A new person signs in with a code to the email typed, and the project is on their list (redix-api #190 R5, D11) | The API; `Users.create` | `patrol_test/users/new_user_test.dart`: redix-api #190 R5 |
| An email is all a new person needs; with none, or one that cannot be an address, the form says so and nothing is sent (redix-api #190 D11, D12) | `NewUserScreen`, `person_rules.dart` | `new_user_test.dart`: redix-api #190 D11, D12; `patrol_test/users/new_user_test.dart`: AC-55.1 |
| An email an account holds adds that person under their own name; someone already in the project is refused with its own line (redix-api #190 D11) | The API; `NewUserScreen` | `new_user_test.dart`: redix-api #190 D11; `patrol_test/users/new_user_test.dart`: redix-api #190 D11 |
| A mobile another account holds is refused with its own line (redix-api #190 D3, R17) | The API; `EditUserDialog`, `NewUserScreen` | `users_test.dart`: redix-api #190 D3; `patrol_test/users/new_user_test.dart`: redix-api #190 R17 |
| A person who typed no name shows as their email, once (redix-api #190 D12) | `UserRow`, `person_rules.dart` | `users_test.dart`: redix-api #190 D12 |
| A refusal shows its own line, and nothing typed is lost | `Users`, `NewUserScreen` | `new_user_test.dart`: an email the API refuses, redix-api #190 D11 |
| redix-api #127 AC-55.1: the form asks for the email and sends it; an email the API refuses says why, keeping what was typed | `NewUserScreen`, `Users.create` | `new_user_test.dart`: the form asks for the email, an email the API refuses; `patrol_test/users/new_user_test.dart` |
| redix-api #127 AC-55.1: Edit starts from the email and sends a changed one with the name and mobile; one another account holds stays in the dialog saying so | `EditUserDialog`, `Users.edit` | `users_test.dart`: Edit starts from the email, an email another account holds; `patrol_test/users/change_user_test.dart` |
| A row shows the email alone when there is no mobile | `UserRow` | `users_test.dart`: a row shows |
| redix-api #107 R2: what the API's users rules would refuse is refused before anything is sent, with the API's word and in its order: a role name past `roleNameMaxLength`; an email left empty or that cannot be an address; a name past `personNameMaxLength`; a mobile with anything but digits after one plus, or past `mobileMaxLength`. New user and Edit ask one owner, `person_rules.dart`, through `Users` | `person_rules.dart`, `Users.create`, `Users.edit` | `person_rules_test.dart`; `new_user_test.dart`, `users_test.dart` |
| redix-api #112 R8, #107 R2: a permission request's reason, and a refusal's, empty or past `permissionReasonMaxLength`, is refused before it is sent, with the API's word | `_refusalOfReason` in `permission_requests.dart` | `permission_requests_test.dart`: R8, redix-api #107 R2 |
| Disabling asks first and says what it means; Cancel changes nothing | `UsersScreen`, `ConfirmDialog` | `users_test.dart`: disabling asks first |
| A refused change stays in its dialog with what was typed | `ChangeDialog` | `users_test.dart`: a refused edit |
| Without a network the list and the form say so | `ApiList`, `NewUserScreen` | `users_test.dart`, `new_user_test.dart`: without a network |
| redix-api #126 D1: Disable makes a person inactive in this project alone, through its route; they stay listed, muted with «معطّل», and Enable makes them active again | `Users`, `UserRow`, `UsersScreen` | `users_test.dart`: Disable makes a person inactive through this project's route |
| redix-api #126 D1: a person inactive in another project shows active in this one | `User.isInactive`, which reads this project's line | `users_test.dart`: a person inactive in another project |
| redix-api #126 R8: the last manager of a project cannot be made inactive in it, «users.lastManager» | The API; `UsersScreen` shows the refusal | `users_test.dart`: making the last manager inactive is refused |
| Every row has the whole menu | `UserRow` | `users_test.dart`: every row has the whole menu |
| redix-api #126 R2, R4, R5: a person inactive in a project still signs in; his project list shows it gray with «حسابك غير مفعّل في هذا المشروع.»; every call about it is refused as for a project he is not in, and the list replaces it at the next renewal | The API; `ProjectChoice`, `HomeScreen` (UC-010) | `projects_test.dart`, `home_test.dart`; `patrol_test/auth/sign_in_test.dart` |
| AC-N03: right to left in Arabic, left to right in English, nothing off a screen 360 points wide | Each screen | `settings/account_test.dart`: AC-N03, once per language |

## Left to later use cases

| What | Use case |
| --- | --- |
| A user's roles on the row | UC-008, UC-009 |
| A cash custody created with the user | UC-015 |

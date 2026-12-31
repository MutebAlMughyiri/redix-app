[Documentation](../README.md) › UC-003

# UC-003: Change password

**Retired: the owner, 2 Dec 2026, redix-api #190 "Sign in by a code sent to the email, Google the second way: every account gets an email and a mobile first, then the password goes": no account has a password, so there is none to change. Read [UC-002](UC-002-sign-in.md).**

**What it is for:** replacing the password; above all the temporary one a new user receives, which must be changed before anything else (AC-02.1).
**Who uses it:** every signed-in user, from Settings; a user with a temporary password is sent here and cannot reach any other screen.
**Issue:** redix-app #24; the API side is redix-api #22.

## Screen

Change password, `ChangePasswordScreen` at `/change-password`:

| Element | `Key` | Does |
| --- | --- | --- |
| Current password | `ChangePasswordScreen.currentKey` | The password used to sign in today |
| New password | `ChangePasswordScreen.newKey` | At least 8 characters, different from the current one |
| New password again | `ChangePasswordScreen.confirmKey` | Must match; Enter saves |
| Save | `ChangePasswordScreen.submitKey` | Sends the change; disabled while waiting |
| Message | `ChangePasswordScreen.messageKey` | One line saying why the change was refused |

## API calls

| Call | When |
| --- | --- |
| `POST /auth/change-password`, with the access token | The user taps Save; through `ApiRequests.post`, which renews an expired access token once and sends again |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| A temporary password leads straight to the change screen (AC-02.1) | `RedixApp` router redirect | `change_password_test.dart`: signing in with a temporary password; `patrol_test/auth/change_password_test.dart` against the real API |
| The change cannot be skipped while the password is temporary | `RedixApp` router redirect | `change_password_test.dart`: cannot be skipped |
| A changed password opens home | `Session.changePassword` | `change_password_test.dart`: a changed password opens home |
| New passwords that differ are caught before anything is sent | `ChangePasswordScreen` | `change_password_test.dart`: new passwords that differ |
| redix-api #107 R2: a new password the policy refuses, or the current one again, is refused before anything is sent, with the API's word; a wrong current one only the API knows | `Session.changePassword`, `keepsPasswordPolicy` | `change_password_test.dart`: redix-api #107 R2 |
| A refusal shows its own line: wrong current password, locked, or a weak new password | `Session.changePassword`, the API's `code` | `change_password_test.dart`: a refusal from the API |
| An expired access token is renewed once and the request sent again | `ApiRequests.post` | `change_password_test.dart`: an expired access token |
| Without a network the change says so | `Session.changePassword` | `change_password_test.dart`: without a network |
| A server answer that names no refusal says the server could not change it, never that there is no connection | `refusalOf`, `answerOf` in `lib/api/api.dart` | `change_password_test.dart`: a server answer that names no refusal |
| Opened by choice from Settings, the screen has a way back | `ChangePasswordScreen` (`AppBar`) | `settings/account_test.dart`: the password change opens from Settings |

[Documentation](../README.md) › UC-077

# UC-077: Email the notices

**What it is for:** each person learns by email what the bell tells them, as they choose: the welcome to a project and the day's withdrawals until turned off, any other kind once turned on.
**Who uses it:** everyone with an account, each choosing in Shared settings. The mails, the courier that sends them and the rules on which address may receive them are the API's: redix-api's UC-077.
**Issue:** redix-api #124 "Emails: the daily report, a new user and every action, from templates and an actions enum".

## Screens

| Screen | `Key` | Does |
| --- | --- | --- |
| Shared settings | `SharedSettingsScreen.emailsKey` | «البريد الإلكتروني», «2 مفعّلة» under it, how many kinds are mailed, opening its dialog (R2) |
| The email choices' dialog | `SharedSettingsScreen.emailsExplainKey`, `emailsNotProvenKey`, `emailKindKey(kind)`, `ChangeDialog.saveKey` | What it is for, why only the welcome is mailed while the address is unproven, and a switch for each kind the API lists, named as the bell names it; `PUT /me/emails` keeps them |
| Notifications | `NotificationsScreen.rowKey(id)` | «أُضفت إلى المشروع…» and the project; tapping opens the project's Home (R3) |
| Sign-in | - | The code's and Google's sign-in send the phone's language, which the person's emails are written in (R5) |

## Rules and where they are proven

| Rule | Test |
| --- | --- |
| R2: the choices set in Shared settings are kept, the welcome and the day's withdrawals on until turned off | `patrol_test/settings/emails_test.dart`: UC-077 R2 |
| R3: the bell welcomes a person added to a project, and tapping it opens the project's Home | `patrol_test/settings/emails_test.dart`: UC-077 R3 |

The choices are `EmailChoices`, an `ApiObject` at `/me/emails`, read as Shared settings opens; the dialog lists the kinds in the order the API answers them, so a kind the API adds needs no app change beyond its words.

[Documentation](../README.md) › UC-002

# UC-002: Sign in with a code sent to the email

**What it is for:** getting into the app with a code sent to the person's email, or, the second way, with the Google account that holds it (redix-api #190 R1, R20); and once signed in, staying in, offline too.
**Who uses it:** everyone. An email no account holds gets its account as its code is typed, or as Google proves it (R19).
**Issue:** redix-app #23; the API side is redix-api #21, and redix-api #190 "Sign in by a code sent to the email, Google the second way: every account gets an email and a mobile first, then the password goes". The password, the username and the forgotten password (redix-api #127) went with #190 (R3).

## Screens

[Sign in](../guide/sign-in.md), `SignInScreen` at `/sign-in`:

| Element | `Key` | Does |
| --- | --- | --- |
| Logo | `SignInScreen.logoKey` | The app icon, at the top of the screen |
| App name | `SignInScreen.titleKey` | Under the logo: REDIX |
| Hint | `SignInScreen.hintKey` | What to do |
| Email or mobile number | `SignInScreen.loginKey` | The email, or the mobile an account keeps |
| Fingerprint | `SignInScreen.unlockKey` | An icon beside the field, on a phone that keeps a session (UC-011) |
| Send sign-in code | `SignInScreen.sendCodeKey`, `.label` | Asks for the code, in the phone's language; opens the code screen |
| The agreement line: signing in agrees to the terms of use and the privacy policy, each name a link | `SignInScreen.agreementKey`, the links `LegalPage.terms.key` and `LegalPage.privacy.key` with `.label` | For everyone, under Send code; a link opens its page in the phone's browser (redix-api findings row 441) |
| «أو» and Google | `SignInScreen.orKey`, `SignInScreen.googleKey` | Where the instance offers Google (redix-api #188 R7) |
| Message | `SignInScreen.messageKey` | One line: why no code was sent, or why the last session ended |

`SignInCodeScreen`, which the router lets anyone reach without a session:

| Element | `Key` | Does |
| --- | --- | --- |
| Where the code went | `SignInCodeScreen.sentKey` | Names the email typed; for a mobile it names none |
| Code | `SignInCodeScreen.codeKey` | The four digits, on a number keyboard, offered by the phone that read them |
| Sign in | `SignInCodeScreen.submitKey` | Sends the code |
| Send another code | `SignInCodeScreen.anotherKey` | Asks again, whenever tapped |
| Message | `SignInCodeScreen.messageKey` | Why a code was refused, or not sent again |
| Back | The bar's arrow | The email, as it was typed |

## API calls

| Call | When |
| --- | --- |
| `POST /auth/sign-in-code`, with `Accept-Language` the phone's language | Send sign-in code; Send another code |
| `POST /auth/sign-in-code/finish` | Sign in |
| `GET /auth/google/start`, in the phone's browser; `POST /auth/google/finish` | Google (redix-api #188) |
| `POST /auth/refresh` | At start, when the phone keeps a session; when the app comes back to the screen; 30 seconds before the access token runs out, at the `accessTokenExpiresAt` of the last session answer; after a refused request (redix-api #126 R6) |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| Without a session every screen leads to sign-in | `RedixApp` router redirect | `sign_in_test.dart`: without a session |
| The code screen counts down, under where the code went, the minutes its code may still be typed, «تنتهي صلاحية الرمز بعد 1:59», from when it was asked; once they are out it says «انتهت صلاحية الرمز. أرسل رمزًا آخر.» in the error's style and Sign in is gray, until Send another code starts them again (the owner, 11 Dec 2026); the line is `CodeCountdown`, which «بريدي» holds too (redix-api findings row 508) | `SignInCodeScreen`, `CodeCountdown`, `LocalConfig.codeTimeLeft`, `AppConfig.codeLifetime` | `patrol_test/auth/sign_in_test.dart`: the owner, 11 Dec 2026 |
| After a first start with no network the app holds no code lifetime, so asking for a code reads the API's config again first, and the code counts down rather than showing as expired at once (redix-api findings row 507) | `SignIn.askForCode`, `AppConfig.holdCodeLifetime` | `patrol_test/auth/sign_in_test.dart`: redix-api findings row 507 |
| The phone keeps the email or mobile it asked a code for, and when; reopened while that code may still be typed (the API's `codeLifetimeMinutes`, 2), the app opens at the code screen over sign-in, the email under it as typed; the right code forgets them, a wrong one keeps them (redix-api findings row 445, the owner, 5 Dec 2026) | `LocalConfig.keepCodeAskedFor`, `LocalConfig.loginWaitingForCode`, `LocalConfig.forgetCodeAsked`, `SignInScreen`, `AppConfig.codeLifetime` | `sign_in_test.dart`: redix-api findings row 445 (four); `patrol_test/auth/sign_in_test.dart`: redix-api findings row 445 |
| One line under Send code, for everyone, says signing in agrees to the terms of use and the privacy policy, each name a link that opens its page; signed in, it is gone (redix-api findings row 441, the owner, 5 Dec 2026) | `SignInAgreement`, `LegalPage` | `sign_in_test.dart`: redix-api findings row 441 (both); `patrol_test/auth/sign_in_test.dart`: redix-api findings row 441 |
| The right code opens home (FR-01, R1) | `SignIn.withCode`, router redirect | `sign_in_test.dart`: FR-01, NFR-09; `patrol_test/auth/sign_in_test.dart` against the real API |
| The session is kept only in the Keychain or Keystore (NFR-09) | `Session`, `flutter_secure_storage` | `sign_in_test.dart`: FR-01, NFR-09 |
| One field takes an email or a mobile; what is neither is refused here before anything is sent, with the API's word (R16, redix-api #107 R2) | `SignIn.askForCode`, `person_rules.dart` | `sign_in_test.dart`: redix-api #190 R1, R16; `person_rules_test.dart`: redix-api #190 R16 |
| A mobile typed in Arabic digits is sent in Western digits, and the next screen names no email (R16) | `SignIn.askForCode`, `SignInCodeScreen` | `sign_in_test.dart`: redix-api #190 R16; `patrol_test/auth/sign_in_test.dart`: redix-api #190 R17 |
| A wrong code says so above the code, which stays to be typed again; one that cannot be right is refused here, spending none of the API's tries (R6, R18) | `SignInCodeScreen`, `SignIn.withCode`, `email_code.dart` | `sign_in_test.dart`: redix-api #190 R6, R18; `patrol_test/auth/sign_in_test.dart`: redix-api #190 R6 |
| The code field opens the number keyboard, offers the code the phone read, and is ready to type in; the arrow goes back to the email as it was typed (R14) | `SignInCodeScreen` | `sign_in_test.dart`: redix-api #190 R14, two tests |
| Another code is asked for at once, as often as tapped (the owner, 11 Dec 2026) | `SignInCodeScreen` | `sign_in_test.dart`: the owner, 11 Dec 2026 |
| The code is asked in the phone's language (AC-02.10) | `SignIn.askForCode`, `Accept-Language` | `my_email_test.dart`: redix-api #127 AC-56.1, AC-02.10 |
| The code screen opened with no email to sign in as leads to sign-in | The route's redirect | `sign_in_test.dart`: redix-api #190 R1 |
| An email no account holds gets its account as its code is typed, and a list to start a project from (R19) | The API; `ProjectsScreen` | `patrol_test/auth/sign_in_test.dart`: redix-api #190 R19 |
| The Google button stands under the code's, under «أو», only where the instance offers it; its link trades the code once, with the verifier this phone kept (R20, redix-api #188 R7, R8) | `GoogleSignInButton`, `SignIn.finishGoogleSignIn` | `google_sign_in_test.dart`, five tests |
| Without a network, sign-in says so | `SignIn.askForCode`, `SignIn.withCode` | `sign_in_test.dart`: without a network sign-in says there is no connection |
| A server answer that names no refusal says the server could not sign in, never that there is no connection | `refusalOf`, `answerOf` in `lib/api/api.dart` | `sign_in_test.dart`: a server answer that names no refusal |
| A kept session opens home directly and is renewed in the background | `Session.restore` | `sign_in_test.dart`: a kept session |
| Without a network a kept session stays open, so work goes on offline (FR-16) | `Session.restore` | `sign_in_test.dart`: without a network a kept session; `patrol_test/auth/sign_in_test.dart`: FR-16 |
| A session the API refuses ends on sign-in with a notice (AC-01.3, NFR-09) | `Session.restore` | `sign_in_test.dart`: a kept session the API refuses |
| redix-api #126 R6: the session renews on its own when the app opens, when it comes back to the screen and 30 seconds before its access token runs out, one renewal waiting at a time and none after sign-out; each of these renewals reads the project list again. A renewal after a refused request reads nothing again, so an API that refuses even a renewed token is renewed and read once more, never in a loop; requests refused with one token renew once, and those whose token a renewal already replaced are sent again with the new one (redix-api #232) | `Session.renew`, `Session._renewAfterRefusal`, `Projects` | `session_renewal_test.dart`; `projects_test.dart`: redix-api #232: an expired access token is renewed once for the lists refused with it at once |

## Left to later use cases

The user's projects after sign-in (UC-010).

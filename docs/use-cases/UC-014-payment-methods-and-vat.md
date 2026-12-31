[Documentation](../README.md) › UC-014

# UC-014: Manage payment methods

**What it is for:** keeping the payment methods entries choose from (FR-40).
**Who uses it:** whoever holds `seePaymentMethods` reads them; `addPaymentMethods`, `editPaymentMethods`, `disablePaymentMethods` and `deletePaymentMethods` each work their own choice, which Finance holds (redix-api #208 R3). A finished project shows them with nothing to change.
**Issue:** redix-app #33; the API side is redix-api #32.

## Screens

The canvas has no screen for this (findings row 7), so it is built from Material's parts, as Categories and items is. A project has no VAT rate to set: the VAT statement's workbook works the VAT out at the config row `vatRatePercent` (redix-api #96, D18).

The home of a project, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Payment methods | `HomeScreen.paymentMethodsKey` | Opens the screen below with `seePaymentMethods`; gray, saying so, without it (redix-api #208 R1) |

[Payment methods](../guide/payment-methods.md), `PaymentMethodsScreen` at `/projects/:projectId/payment-methods`:

| Element | `Key` | Does |
| --- | --- | --- |
| Add | `PaymentMethodsScreen.addKey` | Opens the name dialog |
| A method's name | `PaymentMethodsScreen.nameKey(id)` | |
| That it is disabled | `PaymentMethodsScreen.disabledKey(id)` | |
| Its menu | `PaymentMethodsScreen.menuKey(id)` | Rename `renameKey`, Disable `disableKey` or Enable `enableKey`; a method is deleted by swiping its row, `rowKey(id).swipe` (redix-api #102) |
| The name, in a dialog | `OneFieldDialog.fieldKey` | |
| Save, Cancel, in a dialog | `ChangeDialog.saveKey`, `ChangeDialog.cancelKey` | |
| Why refused, in a dialog | `ChangeDialog.messageKey` | |
| The list's states | `ApiListBody.messageKey`, `retryKey`, `emptyKey` | Could not read, and Try again; no methods |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/payment-methods` | Opening the screen, and after every change |
| `POST /projects/{id}/payment-methods`, `.../{methodId}`, `.../{methodId}/disable`, `.../{methodId}/enable`, `.../{methodId}/delete` | Adding, renaming, disabling, enabling and deleting |

## Rules and where they live

| Rule | Code | Test in `test/payment_methods/payment_methods_test.dart` |
| --- | --- | --- |
| Methods show in order, and a disabled one says so | `PaymentMethodRow` | `methods show in order, and a disabled one says so` |
| Adding sends the name and shows the new method | `PaymentMethods.add` | `adding sends the name and shows the new method` |
| A refused name stays in the dialog with its reason | `ChangeDialog` | `a refused name stays in the dialog with its reason` |
| redix-app #109 R10, redix-api #107 R2: a name the naming rule refuses, then a method paying from no account while the project holds some, is refused before anything is sent, with the API's word | `PaymentMethods`, `isNamed` | `payment_methods_test.dart`: redix-api #107 R2; redix-app #109 R10 |
| Renaming starts from the name | `PaymentMethodRow`, `OneFieldDialog` | `renaming starts from the name and sends the new one` |
| A disabled method stays on the list, and Enable brings it back (AC-40.1) | `PaymentMethods.disable`, `enable` | `disabling keeps the method on the list, and enable brings it back` |
| AC-40.2: a method's row names the accounts it pays from, its dialog ticks them, and a new method starts with every account ticked (redix-app #109 R3, D1b) | `PaymentMethodsScreen` | `payment_methods_test.dart`: AC-40.2, twice |
| A swipe deletes a method once confirmed in its row (redix-api #119); a method an expense was paid with is not deleted, and the refusal says to disable it | `PaymentMethods.delete`, `SwipeToRemove` | `redix-api #102: a swipe deletes a method once confirmed in its row (redix-api #119), and the method leaves the list`, `a method an expense was paid with is not deleted, and the refusal says to disable it` |
| A refused change says why | `showRefusalOf` | `a refused disable says why` |
| A number may be typed in Arabic digits, since the app is Arabic first | `parseNumber` | `a typed number reads Western and Arabic digits and thousands separators` |
| A finished project shows them with nothing to change, each ⋮ holding its choices gray (AC-04.1, redix-api #208 R12) | `Project.refusal` | `redix-api #208 R12: a finished project shows its methods with nothing to change, each ⋮ holding its choices gray` |
| Without `seePaymentMethods` their button stands gray (redix-api #208 R1) | `ProjectSettingsCard` | `redix-api #208 R1: without seeing the payment methods their button stands gray` |
| It fits 360 points wide in both languages (AC-N03) | `PaymentMethodsScreen` | `AC-N03` in `test/settings/account_test.dart` |

The real app runs on CI's Android emulators against the real API in `patrol_test/payment_methods/payment_methods_test.dart`, one case per rule.

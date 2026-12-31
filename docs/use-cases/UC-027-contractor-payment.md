[Documentation](../README.md) › UC-027

# UC-027: Record a payment against a contract

**What it is for:** paying against a contract and seeing the effect before saving; the payment names no supplier (redix-api #197 D1).
**Who uses it:** whoever holds `recordEntries`, from **إضافة قيد** on the project's home, choosing the contract's table (UC-022).
**Issue:** redix-app #45; the API side is redix-api #44. Simplified by redix-api #96 "Simple expense"; one screen with the purchase since redix-app #84.

## Screens

`AddEntryScreen` once a contract's table is chosen: the contract is the table the payment goes into (redix-app #84, R11; redix-api #193, R24). The receipt is optional (D16), and a payment has no tax invoice. The fields every entry has, the file, date, amount, account, method and notes, are UC-022's.

| Element | `Key` | Does |
| --- | --- | --- |
| The contract | `AddEntryKeys.tableKey`, `TablePicker.optionKey(id)` | Its row sits under its item in the table sheet, the disabled ones left out |
| Value, Paid, Remaining after this payment | `AddEntryKeys.valueKey`, `paidKey`, `remainingKey` | A contract with no value yet shows no remaining |
| Waiting for approval | `pendingKey` | Shows when anything waits, and counts in what remains |
| The bar | `progressKey` | Gone for a contract with no value yet |
| The alert | `overrunKey` | Shows when this payment goes beyond the value; saving still works |
| Inside, Outside | `insideKey`, `outsideKey`, `outsideExplainKey` | Outside leaves the remaining alone |
| Amount | `amountKey` | Labelled by its column; typed above zero, under its movement type (UC-022, redix-api UC-013) |
| The receipt | `cameraKey`, `filesKey` | The same `InvoiceSection` as the purchase, named for a receipt |

On a contract's card: `ContractsScreen.pendingKey(id)`.

## API calls

`POST /projects/{id}/entries`, through `EntryRecording.record`, the contract being the table (redix-api #110). `GET /projects/{id}/contracts` gives the figures, and the columns of the contract's item are read once it is chosen.

## Rules

Tests are in `test/entries/add_entry_contract_test.dart`.

| Rule | Code | Test |
| --- | --- | --- |
| R10, R11: a contract's table takes the payment, sent with its contract's table | `AddEntryForm.body` | R10, R11 |
| AC-12.1: value, paid and what remains show before saving | `ContractFigures` | AC-12.1: choosing a contract |
| AC-07.1: an overrun alerts with (1,000), and is still saved | `Contract.remainingAfter`, `isOverrunBy` | AC-07.1 |
| redix-api #232 R3: the overrun is compared at two decimals, so a payment that brings what remains to exactly zero raises no alert | `Contract.isOverrunBy` | `entries_test.dart`: redix-api #232 R3 (both) |
| What waits shows beside what was paid, and counts | `Contract.pending` | what waits for approval; `contracts_test`: BR-10 |
| AC-07.2, redix-api #197 R2: a contract with no value yet has no remaining, bar or alert | `ContractFigures` | AC-07.2 |
| AC-13.1: outside, the remaining does not change | `_isOutside` | AC-13.1 |
| AC-14.1, redix-api findings row 517 R3, #211 R14: a deduction is money taken out, raises what remains, and needs no description | `AddEntryScreen` | `add_entry_contract_test.dart`: AC-14.1, redix-api findings row 517 R3; Patrol `add_contractor_payment_test.dart`: AC-14.1, redix-api findings row 517 R3, #211 R14 |
| D16: a payment is sent with no receipt; a receipt taken is kept and sent | `_record` | D16: a payment is sent with no receipt; a receipt taken is kept and sent |
| A disabled contract is not on offer | `GET /entry-tables` | a disabled contract |
| FR-41: its item's custom columns | `_chooseTable` | FR-41 |
| Who may | `HomeScreen._mayEnterEntries` | who holds neither recordEntries nor recordRevenue (redix-api #208 D16); a finished project |
| Fits 360 points wide, in both languages | The screen | `test/settings/account_test.dart`: AC-N03 |
| The real app against the real API | | `patrol_test/entries/add_contractor_payment_test.dart`: R10 pays 35,000 on a contract of 34,000, sees the alert and sends it; `patrol_test/money/contract_figures_test.dart`: the contract's figures as payments move |

[Documentation](../README.md) › UC-026

# UC-026: Record a credit note or a deduction

**What it is for:** recording money coming back.
**Who uses it:** whoever enters an expense, which is Finance and Field.
**Issue:** redix-app #44; the API side is redix-api #43. Simplified by redix-api #96 "Simple expense".

## Screens

No screen of its own. On `AddEntryScreen`, «سحب مبلغ» of «نوع الحركة» makes the purchase a credit note (redix-api findings row 517 R3). It is typed as a plain amount, and the API keeps it negative: its own row with a minus amount, naming no bill (the owner, 12 Nov 2026, redix-api #119 D4), so nothing is asked about a bill and nothing caps it. A saved one opens with «سحب مبلغ» chosen and its amount above zero.

A deduction is the same, money taken out, and says why in its description, «الوصف», where its table has one (D14).

| Element | `Key` | Does |
| --- | --- | --- |
| نوع الحركة | `AddEntryKeys.movementKey`, `movementChoiceKey(movement)` | Its two choices |

## API calls

`POST /projects/{id}/entries` with `movement` `minus` and a plain `amount`.

## Rules

Tests are in `test/entries/add_entry_test.dart`. A table asks «نوع الحركة» where it ticks it (redix-api #211).

| Rule | Code | Test |
| --- | --- | --- |
| AC-14.1, AC-14.2, D4: money taken out sends a plain amount above zero, and names no bill (redix-api UC-013, findings row 517 R3) | `AddEntryForm.body` | `add_entry_test.dart`: AC-14.1, AC-14.2, redix-api UC-013, findings row 517 R3 |
| A saved entry of money taken out opens with «سحب مبلغ» chosen and its amount above zero, and is sent again as one | `_openEntry`, `MovementType.of` | `entries_test.dart`: redix-api #119 D4, UC-013 |
| D14: a deduction with no description is refused with the API's reason | The API's `deductionNeedsDescription` | D14: a deduction with no notes is refused |
| Fits 360 points wide, in both languages | The screen | `test/settings/account_test.dart`: AC-N03 |

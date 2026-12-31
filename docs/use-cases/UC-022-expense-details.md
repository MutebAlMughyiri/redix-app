[Documentation](../README.md) › UC-022

# UC-022, UC-027: Add an entry · إضافة قيد

**What it is for:** adding a purchase or a contractor payment to any table of an item's sheet, from one screen.
**Who uses it:** whoever holds `recordEntries` in the project while it runs, which is Finance and Field.
**Issue:** redix-app #84 "Add entry: one screen for every table, and the home's entries with search"; before it redix-app #41 and #45. Simplified by redix-api #96 "Simple expense".

## Screens

One button, **إضافة قيد**, sits at the bottom of the project's home where **New purchase expense** and **Contractor payment** were (`HomeScreen.addEntryKey(id)`). It opens `AddEntryScreen` at `/projects/:projectId/entries/new`. The rule: **an entry goes into one table of an item's sheet, and the table says what the entry is.** An item's general or named table takes a purchase; a contract's table takes a contractor payment (UC-027). `EntryTable` answers everything the two differ in: the route, the amount's column and word, and the file's word.

An entry is asked its table's columns, in the order of its item's set, each under its column's name: no field is written in the code (redix-api #193 R15). Every set has a date and an amount; the description, the supplier, the account, the payment method, the file, and inside or outside the contract are columns like any other, shown only where the set has them and marked `*` when required. A value is sent under its column's key in `columnValues`. Before a table is chosen nothing is asked. The amount is always typed (R17). The id is made here (`Uuid().v7()`), once per screen, so trying again cannot make a second entry. The file is kept once, on the first save, and again only if it was taken again.

| Element | `Key` | Does |
| --- | --- | --- |
| The title, and the project's name under it | `ScreenTitle` | إضافة قيد, or تعديل when an entry opens to change |
| The file | `AddEntryKeys.cameraKey`, `filesKey`, `invoiceNameKey` | UC-021: under its column's name |
| The description | `AddEntryKeys.descriptionKey` | Where the set has it; a deduction says why here |
| Table | `AddEntryKeys.tableKey`, `TablePicker.optionKey(id)` | A sheet of every table on offer, by category: each item's tables and contracts under it. The field shows the table and then its item in brackets, Contractor A (دفعات العظم) (the owner, 7 Nov 2026), or one name when the two are the same. Its set's columns are read when the set changes; another table of the same set keeps what was typed |
| Searching the tables, and nothing matching | `TablePicker.searchKey`, `noMatchKey` | Keeps every table of an item whose name holds what was typed, and any table whose own name does, in one spelling |
| Date | `AddEntryKeys.dateKey` | Starts at today and picks within the project's period; sent as `date` |
| Supplier, and what is known of it | `AddEntryKeys.supplierKey`, `supplierDetailsKey` | Where the set has it: opens `SupplierPicker`, with its quick add (UC-018, UC-019) |
| A list's column | `AddEntryKeys.columnKey(key)`, `columnOptionKey(key, choiceId)` | A dropdown of the list's choices still offered |
| The movement type | `AddEntryKeys.movementKey`, `movementChoiceKey(movement)`, why refused `movementErrorKey` | Radio buttons «إضافة مبلغ» and «سحب مبلغ», with «بدون» first and chosen where the table does not require it; none chosen on a new entry; labelled by its column (redix-api #211 D2, findings row 517) |
| The contract's figures, inside or outside | `AddEntryKeys.valueKey`, `paidKey`, `remainingKey`, `insideKey`, `outsideKey` | A payment's (UC-027) |
| Amount | `AddEntryKeys.amountKey` | Labelled by its column; typed above zero (redix-api UC-013) |
| Any other value's column | `AddEntryKeys.columnKey(key)` | `ColumnValueField`, by what it holds; marked `*` when required, and in red when refused |
| A column list not read | `AddEntryKeys.messageKey` | |
| An account | `AccountField.accountKey(id)`, its heading `headingKey`, why refused `errorKey` | The offered accounts, in every table (redix-api #193 R60); the only one is already chosen |
| Holds nothing, or none the method pays from | `AccountField.noAccountKey`, `noAccountForMethodKey` | |
| A payment method | `PaymentMethodField.paymentMethodKey(id)` | The active ones; where it is optional «بدون» takes it back |
| Send for approval, Save draft | `AddEntryKeys.sendKey`, `draftKey` | |
| Why refused, and what was saved | `AddEntryKeys.messageKey`, a message | |
| A list not read, and try again | `PaymentChoices.listMessageKey`, `retryKey` | |

`SupplierPicker` gains its title, `SupplierPicker.mostUsedKey`, while nothing is typed and once something was used.

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/entry-tables`, each table with the columns it ticks, `.../contracts/standing`, `.../accounts/offered`, `.../accounts/offered/revenue`, `.../payment-methods` | Opening the screen (redix-api #225 row 637) |
| `GET /projects/{id}/suppliers/search?supplier={supplierId}` | Opening a saved entry: its supplier (redix-api #225 row 637) |
| `GET /projects/{id}/suppliers/search`, `POST /projects/{id}/suppliers` | Choosing the supplier |
| `POST /projects/{id}/attachments` | The first save with a file |
| `POST /projects/{id}/entries`, or `.../entries/{entryId}` for a change | Saving or sending, whatever the table (redix-api #110) |

## Rules

Tests are in `test/entries/add_entry_test.dart`, with the payment's in `add_entry_contract_test.dart` (UC-027).

| Rule | Code | Test |
| --- | --- | --- |
| R5: one إضافة قيد button at the bottom of the home opens the screen | `HomeScreen` | `entries_test`: R5 |
| redix-api #228 (the owner, 28 Dec 2026): a report screen's «إضافة قيد» opens it kept to the screen's tables (`?scope.side=`, `scope.item`, `scope.table`), its list offering those alone and starting in the first once the tables are read; the home's keeps every table and starts in none | `EntryScope`, `AddEntryScreen.scope`, `AddEntryScreen.scopedPathOf`, `TablePicker.keeps` | `report_add_entry_test.dart`: R7, R10, R13 |
| R10: the table decides the kind: an item's table takes the purchase, and the field names it as the table and then its item, مواد (البلاط) | `TablePicker`, `EntryTable.label` | R10: an item's named table |
| R10, R11: a contract's table takes a contractor payment, sent with its contract's table | `AddEntryForm.body`, `EntryTable.id` | `add_entry_contract_test`: R10, R11 |
| R7: only tables taking a purchase or a contractor payment are offered | `GET /entry-tables` | redix-api's UC-022 |
| The table sheet searches the items' and the tables' names, Arabic spelling read as one, and says when nothing matches | `TableSheet._keptOf` | the table sheet searches the items' and the tables' names |
| R12, D10: an entry opens to change in its own table, under the title تعديل | `_openEntry` | `entries_test`: R12, D10; the reason shows at the top |
| Retired: choosing a supplier fills its usual item's general table while none is chosen; a table is chosen before a supplier is asked (redix-api #193 R15) | - | - |
| D10: an entry has one date, sent as its payment date | `AddEntryForm.body` | D10: an expense has one date |
| D3: an entry with no file is sent, with no reason asked | `_record` | D3: an expense with no file is sent |
| Arabic digits count | `parseNumber` | what a person types in Arabic digits counts |
| What was typed is sent, never a figure, with an id made here | `AddEntryForm.body` | saving a draft sends what was typed and chosen, never a figure |
| What is not a number is refused here | `AddEntryForm.whatIsWrong` | what is not a number is refused here |
| redix-api #107 R2: what the API's refusalOfTyped and refusalOfColumns would refuse is refused here, with their words and in their order: an amount with more than two decimals (`isMoney`); an amount not above zero (redix-api UC-013); a column's value `ColumnHolds.accepts` refuses, its field marked; on sending, a required column left empty, the movement type among them (redix-api #211 D2). A deduction needs no reason (#211 R14) | `AddEntryForm.whatIsWrong`, `isMoney`, `ColumnHolds.accepts` | `add_entry_test.dart`, `one_entry_test.dart`: redix-api #107 R2; `number_format_test.dart`; `project_column_test.dart` |
| redix-app #109 R8, redix-api #107 D7, AC-40.4: a payment method paying from no account the person may use says so in the API's word, «اختر حساباً يحق لك الدفع منه» (`expenses.accountNotOffered`), Send stands gray, and a draft is refused with the same word | `AccountField`, `AddEntryForm.whatIsWrong` | `add_entry_test.dart`: redix-app #109 R8, redix-api #107 D7 |
| AC-40.3: only the accounts the chosen method pays from are offered; one left is chosen already (redix-app #109 R5). Retired: the method asked before any account (#109 R1), and one account named on a line (#109 D2) (redix-api #193 R8) | `AccountField` | `add_entry_test.dart`: AC-40.3, twice |
| redix-api #211 D2, findings row 517: the movement type starts empty; a table requiring it does not send an entry without one and keeps it as a draft, and offers no «بدون»; one chosen is changed for another, never taken back | `AddEntryFields`, `AddEntryForm.whatIsWrong` | `add_entry_test.dart`: redix-api #211 D2, D8 and redix-api #211 D2; Patrol `entries/returns_test.dart`: R2, twice |
| redix-api #211 R14: a deduction, on either kind, is sent with no description; a table that wants one marks the description required | `AddEntryScreen` | Patrol `add_purchase_test.dart`, `add_contractor_payment_test.dart`: AC-14.1, redix-api findings row 517 R3, #211 R14 |
| FR-09: a file is kept first and named | `_record` | FR-09; a refusal stays on the screen; a picture taken again; a file the API refuses |
| AC-41.1, FR-41, redix-api #196 R3, D3: the columns the table ticks are drawn in the project's one order, marked and sent, a list's choice by its id; none before a table is chosen; redix-api #193 R15: the file is asked under its column's name | `ColumnValueField`, `ProjectColumns`, `EntryTable.asks`, `ColumnHolds.toSend` | AC-41.1; FR-41; choosing another item; redix-api #196 D3; redix-api #193 R15, twice |
| redix-api #193 R60: every table asks the account; D4: a stopped choice is not offered | `AccountField`, `ProjectColumn.offeredTo` | redix-api #193 R60; D4 |
| redix-api #196 D5: another table asking the same column keeps what was typed, a column being one in every table | `_chooseTable` | `add_entry_test.dart`: redix-api #196 D5 |
| FR-41, redix-api #107 R2, #196 R8: sent for approval, a column of any kind the table requires left empty is refused here with the API's word, its field marked; a draft is kept with it empty | `AddEntryForm.whatIsWrong`, `EntryTable.requires` | AC-41.1, redix-api #107 R2: a required custom column; redix-api #196 R8, once per kind; FR-41, redix-api #107 R2: a draft is kept with a required column empty |
| BR-11, redix-api #107 R2, R8: a description longer than the API's `entryDescriptionMaxLength`, read from `GET /config`, is refused here with the API's word | `AddEntryForm.whatIsWrong`, `AppConfig.isTooLong` | BR-11, redix-api #107 R2, R8: a description longer than |
| redix-api #196 R7, R8: a column the table requires is marked, and one it no longer ticks is asked no more, whatever it holds but the five fixed ones | `EntryTable.asks`, `EntryTable.requires`, `AddEntryForm.asked` | redix-api #196 R7, R8 |
| redix-api #129 R3: the unit price and the quantity are fields of their columns, sent under their keys, and a table without them asks neither; the supplier may be left empty; redix-api #193 R17: the amount is typed whatever they say | `AddEntryForm.asked`, `AddEntryForm.body` | redix-api #129 R3, twice; redix-api #193 R17 |
| Open question 4: Field is offered only what they hold; Finance chooses any | `OfferedAccounts` | open question 4; ChargeAnyAccount; someone who holds nothing |
| AC-40.1: a disabled method is not offered | `PaymentMethodField` | a disabled payment method |
| FR-44: Field reaches the sheet and its quick add from the entry (findings row 79) | `_pickSupplier` | findings row 79; Patrol |
| AC-43.1: the title over what was used most | `SupplierSearch.leadsWithMostUsed`, `MostUsedHeading` | `supplier_picker_test`: AC-43.1 |
| Who may | `HomeScreen._mayEnterEntries` | who holds neither recordEntries nor recordRevenue (redix-api #208 D16); a finished project; `permission_gates_test` |
| AC-N03: it fits 360 points wide, in both languages | The screen | `settings/account_test`: AC-N03 |

In the real app on CI, `patrol_test/entries/add_purchase_test.dart` and `patrol_test/suppliers/quick_add_supplier_test.dart` follow Field from the home through the supplier's quick add to sending for approval, and `patrol_test/entries/add_contractor_payment_test.dart` pays a contractor from the same screen.

[Documentation](../README.md) › [Use cases](../README.md) › UC-040 to UC-044

# UC-040 to UC-044, and UC-022's third source: Money that moves without an expense

**Purpose:** see where the money is, compare the accounts with the books, and record money into a revenue sheet such as رأس المال, and out of it.

**Who uses it:** whoever holds `reconcileAccounts` enters these (redix-api #208 R3). Everyone sees the accounts and the difference; a table of رأس المال is seen as any table is (BR-31).

`ApiObject` now owns reading and changing anything the API owns; `ApiList` is one of those that holds a list.

Money a partner pays from their own is entered into their table (redix-api #96, D27; #193, R33), so no account belongs to a partner, and the reconciliation has no "owed to partners" line (redix-api #99).

| Rule | Code | Test |
| --- | --- | --- |
| AC-24.1: the card shows the surplus, the total, and the difference in brackets | `ReconciliationCard` | `AC-24.1: the card shows the surplus, the total, and the difference in brackets` |
| Pulling Accounts down reads the card above the accounts again; there is no Refresh button (the owner, 9 Nov 2026) | `AccountsScreen` (`alsoRefresh`) | `the owner, 9 Nov 2026: there is no Refresh button, and pulling the list down reads the card above the accounts again` |
| Typing a balance shows the total and the difference, and saving sends each | `ReconcileScreen` | `typing a balance shows the total and the difference, and saving sends each` |
| A balance left empty stops it before it is sent | `ReconcileScreen._save` | `a balance left empty stops it before it is sent` |
| Only whoever holds `reconcileAccounts` enters balances, and only `transferMoney` transfers; everyone sees the card (redix-api #208 R3) | `AccountsScreen`, `Project.refusal` | `only whoever holds transferMoney transfers and reconcileAccounts enters balances: both bottom buttons are grayed for anyone else, and everyone sees the card` |
| Transfers between accounts are UC-015's: their removal of 8 Nov 2026 was undone on 10 Nov (the owner) | `AccountsScreen`, `TransferDialog` | `transfers_history_test.dart`: FR-23, AC-23.1 |
| R3, R5, R13, redix-api #193 R33: Finance finds the revenue items, رأس المال among them with its partners' tables; the search finds رأس المال by its name in either spelling; R9: whoever moves no money finds none of them | `TablePicker`, `EntryTable` | `one_entry_test.dart`: R3, R5, R13; redix-api #109 (the search); R9; `permission_gates_test.dart`: two gates |
| Money put in with its receipt is sent for approval through the one route, asking no payment method; with «سحب مبلغ» of «نوع الحركة», it is taken out (redix-api #110, #193 R36, findings row 517 R3) | `AddEntryScreen` | `one_entry_test.dart`: R8; R7 |
| A contribution is one amount, sent as it is, its receipt optional like every entry's: no "paid in cash", no reason, no second amount and no warning (the owner, 8 Nov 2026; AC-25.1 and BR-23 retired) | `AddEntryScreen`, `EntryFile` | `one_entry_test.dart`: the owner, 8 Nov 2026: a contribution is one amount |
| R3: revenue is sent for approval on its item and table; an amount that is no number stops it | `AddEntryScreen._body`, `AddEntryScreen._whatIsWrong` | `one_entry_test.dart`: R3; R10 |
| Revenue, رأس المال's too, is saved as a draft or sent, kept on the phone without a network, and fixed after a rejection, as an expense is; redix-api #101 D9 is reversed (redix-api #110) | `AddEntryScreen`, `EntryRecording` | `one_entry_test.dart`: R8, D6; R8, D12; R14, two tests |
| R12: a shared file offers New entry, and goes with a table of رأس المال picked in Add entry | `ShareScreen`, `AddEntryScreen` | `one_entry_test.dart`: R12 |
| R16, redix-api #193 R38: Approvals names an entry by its table and its sheet, and says its kind; Purchases leaves revenue out | `PendingApproval.title`, `kindWordKey` | `approvals_test.dart`: two R16 tests |

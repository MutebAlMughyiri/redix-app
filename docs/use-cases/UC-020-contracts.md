[Documentation](../README.md) › UC-020

# UC-020: Manage contracts

**What it is for:** recording what each contract promises, and following each contract's value, paid and remaining. A contract is named by its table and names no contractor; a value left empty is a contract with no value set yet (redix-api #197).
**Who uses it:** `addContracts`, `editContracts` and `disableContracts` each work their own choice, which Finance holds (redix-api #208 R3). Every member reads them (`seeContracts`).
**Issue:** redix-app #39; the API side is redix-api #38.

## Screens

Built from the canvas (`Contracts.dc.html`): the filters with their counts, and each contract's card. What was paid comes from the API, since UC-027 "Record a contractor payment".

The project's home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Contracts | `HomeScreen.contractsKey(id)` | Opens the screen below, for everyone with access |

[Contracts](../guide/contracts.md), `ContractsScreen` at `/projects/:projectId/contracts`:

| Element | `Key` | Does |
| --- | --- | --- |
| Add contract | `ContractsScreen.addKey` | Opens the dialog; gray without `addContracts` or in a finished project |
| A filter, with its count | `ContractsScreen.filterKey(filter)` | Keeps all contracts, those overrun, or those with no value yet |
| Its name, its table's | `ContractsScreen.nameKey(id)` | |
| The item, and unit price and quantity | `ContractsScreen.termsKey(id)` | |
| The notes | `ContractsScreen.contractNotesKey(id)` | Shown when there are any |
| How it stands | `ContractsScreen.standingKey(id)` | Disabled, contract overrun, no value yet, not started, or in progress |
| Value, Paid, Remaining | `ContractsScreen.valueOfKey(id)`, `paidKey(id)`, `remainingKey(id)` | An overrun shows in brackets, in red; a contract with no value yet shows no remaining |
| The bar of how much is paid | `ContractsScreen.progressKey(id)` | |
| A contract's card, tapped | `ContractsScreen.nameKey(id).body` | Opens its own table, the contract's report, with `seeReports` (redix-api #131) |
| A contract's menu | `ContractsScreen.menuKey(id)` | Always: it holds its files |
| Amend, Disable, Enable, in the menu | `ContractsScreen.editKey`, `disableKey`, `enableKey` | Always there; Amend works with `editContracts`, Disable and Enable with `disableContracts`, each gray with its reason otherwise or in a finished project (redix-api #208 R12) |
| PDF, Excel, in the menu | `ContractsScreen.fileKey(kind)` | Hand on the contract's file with `generateReports`; gray without it, saying why under its name (redix-api #131) |
| The name, in the dialog | `ContractsScreen.tableNameKey` | The table's name; left empty, the contract takes its item's (redix-api #197 R4) |
| The item, in the dialog | `ContractsScreen.itemKey`, starting from what it has; a contract with payments moves with them (redix-api #200 D1) | An `ItemPicker` of the active items of expenses |
| The value, unit price, quantity and notes, in the dialog | `ContractsScreen.valueKey`, `unitPriceKey`, `quantityKey`, `notesKey` | Each optional; a value left empty is none set yet |
| Save, in the dialog | `ChangeDialog.saveKey` | |
| Why refused, in the dialog | `ChangeDialog.messageKey` | |
| The list's states | `ApiListBody.messageKey`, `emptyKey` | Could not read; no contracts |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/contracts?filter=&text=&before=` | Opening the screen, after every change, a filter, a search, and scrolling to the end of a full page (redix-api #235) |
| `GET /projects/{id}/contracts/count` | With every read of the list: how many each filter keeps (redix-api #235 D7) |
| `GET /projects/{id}/categories/offered?itemType=contractorPayments` | Opening the screen with `addContracts` or `editContracts` |
| `POST /projects/{id}/contracts`, `.../{contractId}`, `.../{contractId}/disable`, `.../enable` | Adding, amending, disabling and enabling |

## Rules and where they live

| Rule | Code | Test in `test/contracts/contracts_test.dart` |
| --- | --- | --- |
| Each contract shows its name, item and figures (FR-07, redix-api #197 R4); a contract belongs to the project, not a unit (redix-api #96) | `ContractCard`, `ContractHeading`, `ContractProgress` | `FR-07, AC-31.1, redix-api #197 R4: each contract shows its name, item and figures` |
| What waits shows beside what was paid, with what remains once it is approved, the figure Add entry works from (the owner, 10 Nov 2026); a contract with no value yet has none. The remaining itself counts only what was approved (BR-10) | `ContractProgress` | `BR-10: what waits for approval shows beside what was paid, and leaves the remaining alone`, `a contract with no value yet has nothing to remain, so what waits stands alone` |
| It shows what remains, and how it stands (AC-07.1) | `ContractProgress`, `ContractHeading`, `Contract.standingWordKey` | `AC-07.1: a contract shows what remains of it, and how it stands` |
| An overrun shows in brackets, with an alert (AC-07.1) | `ContractCard`, `ContractProgress`, `formatMoney` | `AC-07.1: an overrun shows its remaining in brackets, with an alert` |
| A contract with no value yet, a value of 0, has no remaining and no alert (AC-07.2, redix-api #197 R2) | `ContractProgress`, `Contract.hasNoValue` from the API | `AC-07.2, redix-api #197 R2: a contract with no value yet adds up, with no remaining and no alert` |
| Nothing paid is not started | `Contract.standingWordKey` | `a contract with nothing paid has not started` |
| The filters count their contracts and keep only those, both answered by the API (redix-api #235 D7) | `ContractFilter`, `Contracts.counts`, `Contracts.filter` | `the filters count their contracts and keep only those` |
| A filter that keeps no contract says there are none rather than showing a blank page | `ApiListBody` | `a filter that keeps no contract says there are none rather than showing a blank page` |
| redix-api #197 R1, R4: adding sends the name, item and terms, and asks no contractor | `ContractDialog`, `Contracts.add` | `redix-api #197 R1, R4: adding sends the name, item and terms, and asks no contractor` |
| redix-api #107 R2, #197 R4: a name longer than the API's `nameMaxLength` is refused before anything is sent, with the API's word | `Contracts._refusalOf` | `UC-020, redix-api #107 R2, #197 R4: a name longer than the API's nameMaxLength …` |
| redix-api #197 R4: a name another table of the item has is refused by the API, in its word, and the dialog stays | `ChangeDialog` | `redix-api #197 R4: a name another table of the item has is refused by the API in its word, and the dialog stays` |
| An item not chosen is left for the API to refuse | `Contracts.add` | `an item not chosen is sent as nothing chosen, which the API refuses by name, and the dialog stays` |
| redix-api #197 R2, R6: a value left empty or 0 is a contract with no value yet; the dialog has no open-value switch | `ContractDialog._save` | `redix-api #197 R2, R3: a value left empty sends 0 …`, `redix-api #197 R6: a value of 0 typed is accepted as no value set yet` |
| Figures that are not numbers are refused before sending | `ContractDialog` | `figures that are not numbers are refused before anything is sent` |
| UC-020, redix-api #107 R2, #197 R6: a value, a unit price or a quantity below zero or with more than two decimals is refused before anything is sent, each in the API's word | `ContractDialog._save`, `isMoney` | `contracts_test.dart`: UC-020, redix-api #107 R2, #197 R6 |
| redix-api #107 R2, R8: notes longer than the API's `contractNotesMaxLength` are refused before anything is sent, with the API's word | `Contracts._refusalOf` | `contracts_test.dart`: UC-020, redix-api #107 R2 |
| redix-api #197 R4: a contract offers its name and item, starting from what it has, and sends them; a refusal stays in the dialog | `ContractDialog`, `Contracts.amend` | `redix-api #197 R4: a contract offers its name and item, starting from what it has, and sends them`, `a refused change of item stays in the dialog and says why` |
| redix-api #200 D1: amending a contract with payments starts from it and still offers its item, which its payments move with | `ContractDialog`, `Contracts.amend` | `redix-api #200 D1: amending a contract with payments starts from it and still offers its item, which moves with them`; Patrol `redix-api #200 D1: a contract with payments moves to another item, its payments with it` |
| Saving with the keyboard up closes it with the dialog | `ChangeDialog` | `saving with the keyboard up closes it with the dialog` |
| Disabled, it stays on the list, marked, and can be enabled | `ContractCard`, `ContractHeading` | `a disabled contract stays on the list, marked, and can be enabled` |
| A project with no contracts says so | `ApiListBody` | `a project with no contracts says so` |
| Without editing contracts there is nothing to change: a contract's ⋮ holds Edit gray beside its files (redix-api #208 R1) | `Project.refusal`, `rowMenuItem` | `redix-api #208 R1: without editing contracts they show with nothing to change …`; Patrol `contracts_test.dart`: `redix-api #208 R12: a member who only sees the contracts finds nothing to change …` |
| redix-api #131, #208 R3: without `seeContractReports` a contract opens no table, its report being a report | `ContractCard`, `Project.lacking` | `redix-api #131, #208 R3: without seeContractReports a contract shows and opens no table, its report being a report` |
| redix-api #208 R7: a contract that opens nothing says why under its name, as the web's Report does: it needs `seeContractReports` | `ContractHeading`, `Project.lacking` | Patrol `contracts_test.dart`: redix-api #131, #208 R3, R7; the owner, 12 Nov 2026: tapping a contract opens its own table (no reason shown) |
| A contract in a table unticked for the person is not on Contracts, as on the web (the owner, 27 Dec 2026: "Hide it", redix-api findings row 650) | the API's `contracts.Seen` | Patrol `contracts_test.dart`: redix-api findings row 650: a contract whose table is hidden from the person is not on Contracts |
| redix-api findings row 527: a contract's PDF and Excel ask to see its report first, as the API's files do: gray, saying why, without `seeContractReports`, then without `downloadReports` | `ContractCard` | Patrol `contracts_test.dart`: redix-api findings row 527; redix-api #131, #208 R7: without downloadReports |
| redix-api #131, #208 R3: a contract's ⋮ holds its PDF and Excel for whoever holds `downloadReports`, as the API answers a contract's file to whoever sees its table; gray, saying why, for anyone else | `Project.lacking`, `rowMenuItem` | `the owner, 12 Nov 2026, redix-api #131: a contract's ⋮ holds its PDF and Excel …`, `redix-api #131, #208 R3: without downloadReports a contract's ⋮ shows its PDF and Excel gray, saying why …` |
| A finished project shows them with nothing to change (AC-04.1) | `Project.refusal` | `a finished project shows its contracts with nothing to change: a contract's ⋮ holds Edit and Disable gray beside its files` |
| A list that cannot be read says so | `ApiListBody` | `a list that cannot be read says so` |
| It fits 360 points wide in both languages (AC-N03) | `ContractsScreen`, `ContractDialog` | `AC-N03` in `test/settings/account_test.dart` |
| redix-api #235 R1, R5: the contracts come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry; the search and the filters ask the API, which keeps the rows of every page | `PagedList`, `NextPageOnScroll`, `NextPageRow` | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the contracts |
| redix-api #235 D7: a filter counts the API's rows, those of pages not read yet among them, and reading the next page reads no count again | `Contracts.counts`, `Counts` | `test/ui/paged_lists_test.dart`: redix-api #235 D7: a filter counts the API's rows; reading the next page reads no count again |

The real app runs on CI's Android emulators against the real API in `patrol_test/contracts/contracts_test.dart` and `patrol_test/money/contract_figures_test.dart`, one case per rule.

## Left to later use cases

| What | Use case |
| --- | --- |
| The contract's document | UC-021 "Store an invoice or receipt attachment" |
| The contracts report | UC-051 "Contracts report" |

[Documentation](../README.md) › UC-020

# UC-020: Manage contracts

**What it is for:** recording what each contractor was promised, and following each contract's value, paid and remaining.
**Who uses it:** whoever holds `manageSettings` changes them, which is Finance. Everyone with access reads them.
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
| Add contract | `ContractsScreen.addKey` | Opens the dialog; shown with `manageSettings` while the project runs |
| A filter, with its count | `ContractsScreen.filterKey(filter)` | Keeps all contracts, those overrun, or those of open value |
| The contractor | `ContractsScreen.nameKey(id)` | |
| The item, unit, and unit price and quantity | `ContractsScreen.termsKey(id)` | |
| The notes | `ContractsScreen.contractNotesKey(id)` | Shown when there are any |
| How it stands | `ContractsScreen.standingKey(id)` | Disabled, contract overrun, open value, not started, or in progress |
| Value, Paid, Remaining | `ContractsScreen.valueOfKey(id)`, `paidKey(id)`, `remainingKey(id)` | An overrun shows in brackets, in red; an open value shows no remaining |
| The bar of how much is paid | `ContractsScreen.progressKey(id)` | |
| A contract's card, tapped | `ContractsScreen.nameKey(id).body` | Opens its own table, the contract's report, with `seeReports` (redix-api #131) |
| A contract's menu | `ContractsScreen.menuKey(id)` | Always: it holds its files |
| Amend, Disable, Enable, in the menu | `ContractsScreen.editKey`, `disableKey`, `enableKey` | Shown with `manageSettings` while the project runs |
| PDF, Excel, in the menu | `ContractsScreen.fileKey(kind)` | Hand on the contract's file with `generateReports`; gray without it, saying why under its name (redix-api #131) |
| The contractor, in the dialog that adds | `ContractsScreen.contractorKey` | Opens `SupplierPicker` (UC-018), with its quick add (UC-019) |
| The item, in the dialog that adds | `ContractsScreen.itemKey` | An `ItemPicker` of what takes contractor payments |
| A unit, in the dialog that adds | `ContractsScreen.unitKey(id)` | The project's units, and the shared one last |
| The contractor, item and unit, in the dialog that amends | `ContractsScreen.contractorKey`, `itemKey`, `unitKey(id)` while no payment names the contract, starting from what it has; `partiesKey`, read only, once one does | |
| Open-value contract, in the dialog | `ContractsScreen.openValueKey` | Hides the value |
| The value, unit price, quantity and notes, in the dialog | `ContractsScreen.valueKey`, `unitPriceKey`, `quantityKey`, `notesKey` | |
| Save, in the dialog | `ContractsScreen.saveKey` | |
| Why refused, in the dialog | `ContractsScreen.dialogMessageKey` | |
| The list's states | `ContractsScreen.messageKey`, `emptyKey` | Could not read; no contracts |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/contracts` | Opening the screen, and after every change |
| `GET /projects/{id}/categories/offered?itemType=contractorPayments` | Opening the screen with `manageSettings` |
| `GET /projects/{id}/suppliers/search`, `POST /projects/{id}/suppliers` | Choosing the contractor |
| `POST /projects/{id}/contracts`, `.../{contractId}`, `.../{contractId}/disable`, `.../enable` | Adding, amending, disabling and enabling |

## Rules and where they live

| Rule | Code | Test in `test/contracts/contracts_test.dart` |
| --- | --- | --- |
| Each contract shows its contractor, item and figures (FR-07); a contract belongs to the project, not a unit (redix-api #96) | `ContractCard` | `each contract shows its contractor, item and figures` |
| What waits shows beside what was paid, with what remains once it is approved, the figure Add entry works from (the owner, 10 Nov 2026); an open value has none. The remaining itself counts only what was approved (BR-10) | `ContractCard` | `BR-10: what waits for approval shows beside what was paid, and leaves the remaining alone`, `an open-value contract has nothing to remain, so what waits stands alone` |
| It shows what remains, and how it stands (AC-07.1) | `ContractCard`, `Contract.standingWordKey` | `AC-07.1: a contract shows what remains of it, and how it stands` |
| An overrun shows in brackets, with an alert (AC-07.1) | `ContractCard`, `formatMoney` | `AC-07.1: an overrun shows its remaining in brackets, with an alert` |
| An open-value contract has no remaining and no alert (AC-07.2) | `ContractCard` | `AC-07.2: an open-value contract adds up, with no remaining and no alert` |
| Nothing paid is not started | `Contract.standingWordKey` | `a contract with nothing paid has not started` |
| The filters count their contracts and keep only those | `ContractFilter`, `ContractsScreen` | `the filters count their contracts and keep only those` |
| A filter that keeps no contract says there are none rather than showing a blank page | `ApiListBody.keeps` | `a filter that keeps no contract says there are none rather than showing a blank page` |
| Adding sends the contractor, item and terms | `ContractDialog`, `Contracts.add` | `adding sends the contractor, item and terms` |
| A missing contractor is added from the picker | `SupplierPicker` | `a contractor missing from the register is added from the picker and goes on` |
| Nothing chosen is left for the API to refuse | `Contracts.add` | `nothing chosen is left for the API to refuse, and stays in the dialog` |
| An open-value contract asks no value | `ContractDialog` | `an open-value contract asks no value and sends the mark` |
| Figures that are not numbers are refused before sending | `ContractDialog` | `figures that are not numbers are refused before anything is sent` |
| UC-020, redix-api #107 R2: a value not above zero unless open, a unit price or a quantity below zero, any with more than two decimals, are refused before anything is sent, each in the API's word | `ContractDialog._save`, `isMoney` | `contracts_test.dart`: UC-020, redix-api #107 R2 |
| redix-api #107 R2, R8: notes longer than the API's `contractNotesMaxLength` are refused before anything is sent, with the API's word | `Contracts._refusalOf` | `contracts_test.dart`: UC-020, redix-api #107 R2 |
| A contract with no payments offers its contractor, item and unit, starting from what it has, and sends them; a refusal stays in the dialog | `ContractDialog`, `Contracts.amend`, `Contract.hasPayments` | `a contract with no payments offers its contractor, item and unit, starting from what it has, and sends them`, `another unit chosen is what is sent`, `a refused change of contractor stays in the dialog and says why` |
| Amending a contract with payments starts from it, whose contractor and item stay and are not sent | `ContractDialog`, `Contracts.amend` | `amending a contract with payments starts from it, whose contractor and item stay` |
| Saving with the keyboard up closes it with the dialog | `ChangeDialog` | `saving with the keyboard up closes it with the dialog` |
| Disabled, it stays on the list, marked, and can be enabled | `ContractCard` | `a disabled contract stays on the list, marked, and can be enabled` |
| A project with no contracts says so | `ApiListBody` | `a project with no contracts says so` |
| Without keeping the settings there is nothing to change: a contract's ⋮ holds its files alone | `Project.mayManageSettings` | `without keeping the settings the contracts show with nothing to change: a contract's ⋮ holds its files alone` |
| redix-api #131: without «يرى التقارير» a contract opens no table, its report being a report | `ContractCard.mayOpen`, `Project.maySeeReports` | `redix-api #131: without «يرى التقارير» a contract shows and opens no table, its report being a report` |
| redix-api #131: a contract's ⋮ holds its PDF and Excel for whoever holds «يُصدر التقارير», seeing all capital or not; gray, saying why, for anyone else | `ContractCard.mayExport`, `Project.mayTakeReportFiles`, `rowMenuItem` | `the owner, 12 Nov 2026, redix-api #131: a contract's ⋮ holds its PDF and Excel for whoever holds «يُصدر التقارير» …`, `redix-api #131: without «يُصدر التقارير» a contract's ⋮ shows its PDF and Excel gray, saying why …` |
| A finished project shows them with nothing to change (AC-04.1) | `Project.mayManageSettings` | `a finished project shows its contracts with nothing to change` |
| A list that cannot be read says so | `ApiListBody` | `a list that cannot be read says so` |
| It fits 360 points wide in both languages (AC-N03) | `ContractsScreen`, `ContractDialog` | `AC-N03` in `test/settings/account_test.dart` |

The real app runs on a real phone against the real API in `patrol_test/contracts/contracts_test.dart` and `patrol_test/money/contract_figures_test.dart`, one case per rule.

## Left to later use cases

| What | Use case |
| --- | --- |
| The contract's document | UC-021 "Store an invoice or receipt attachment" |
| The contracts report | UC-051 "Contracts report" |

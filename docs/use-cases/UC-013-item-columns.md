[Documentation](../README.md) › UC-013

# UC-013: Manage columns

**What it is for:** deciding what an entry asks and what a report prints, without a code change (FR-41). A project keeps one list of columns of its own, in one order, and each table ticks the ones it asks (redix-api #196 R2, R3). The web sets them up; the app shows them, read only (redix-app #126).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance.
**Issue:** redix-app #32 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; redix-app #126 "Setup only on the web: the app shows main categories, items and columns read only, and keeps export and import". The API side is redix-api's [UC-013](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-013-item-columns.md).

## Screens

The project's settings on its home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Columns | `HomeScreen.columnsKey(id)` | Opens the screen below; shown with `manageStructure` |

[Columns](../guide/columns.md), `ColumnsScreen` at `/projects/:projectId/columns`:

| Element | `Key` | Does |
| --- | --- | --- |
| A column | `ColumnsScreen.rowKey(id)`, `nameKey(id)`, `detailsKey(id)` | Its name, then what it holds, a list's choices, whether reports print it and how many tables tick it |
| Fixed | `ColumnsScreen.fixedKey(id)` | On the five fixed columns (R7) |

The screen has no bottom button, handle or swipe, and a tap opens nothing. A list not read, and Try again, are `ApiListBody`'s.

## API calls

`ProjectColumns`, an `ApiList`, reads `GET /projects/{projectId}/columns` of redix-api's UC-013. The app sends no change of them.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| redix-api #196 R2, D3: Columns opens on the project's columns in their one order | `ColumnsScreen`, `ProjectColumns` | `columns_test.dart`: redix-api #196 R2, D3 |
| A row says what the column holds, a list with its choices, whether reports print it and how many tables tick it | `ColumnsScreen`, `ProjectColumn`, `Categories.tablesTicking` | `columns_test.dart`: UC-013: a row says |
| redix-api #196 R7: the five fixed columns are marked fixed; any other has no mark | `ColumnHolds.isFixed`, `ColumnsScreen` | `columns_test.dart`: redix-api #196 R7; `project_column_test.dart`: redix-api #196 R7, R8 |
| redix-app #126 R1, R2: the app changes no column, for whoever shapes the structure too: no bottom button, handle or swipe, a tap opens nothing, and nothing is sent | `ColumnsScreen` | `columns_test.dart`: redix-app #126 R1, R2 |
| A value is taken as its column holds it: a number or money not below zero with at most two decimals, a text of at most the API's `columnValueMaxLength`; a stopped choice is offered to no new entry | `ProjectColumn.accepts`, `ProjectColumn.offeredTo` | `project_column_test.dart` |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |
| Adding, opening, changing, dragging and removing a column, a list's choices, the facts not offered twice, what a removal takes, and a finished project's gray button (redix-api #107 R2, #196 R2, D3, D4, D6, G2 to G4): **retired** 6 Dec 2026 on the phone (redix-app #126 D1); the web does them, redix-web-automation's `ColumnsTest` | | |
| Column sets, a set's columns, the project's lists and a table's own columns (redix-api #193 R9, R11, R46, R51 to R59, AC-41.2, AC-41.3, AC-41.5): **retired** 6 Dec 2026 (redix-api #196), read the rows above | | |

The real app and API run it together on a real phone in `patrol_test/structure/columns_test.dart`, which takes the guide's picture.

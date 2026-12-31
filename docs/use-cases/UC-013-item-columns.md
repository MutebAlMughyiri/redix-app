[Documentation](../README.md) › UC-013

# UC-013: Manage columns

**What it is for:** deciding what an entry asks and what a report prints, without a code change (FR-41). A project keeps one list of columns of its own, in one order, and each table ticks the ones it asks (redix-api #196 R2, R3). REDIX's web site sets them up and shows them; the app has no screen of them since 7 Dec 2026, the owner: «remove التصنيفات الرئيسية البنود الاعمده from app», and asks at entry the columns a table ticks.
**Who uses it:** whoever records entries: the app has no screen for it (the owner, 7 Dec 2026).
**Issue:** redix-app #32 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; redix-app #126 "Setup only on the web: the app shows main categories, items and columns read only, and keeps export and import". The API side is redix-api's [UC-013](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-013-item-columns.md).

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| A value is taken as its column holds it: a number or money not below zero with at most two decimals, a text of at most the API's `columnValueMaxLength`; a stopped choice is offered to no new entry | `ColumnHolds.accepts`, `ProjectColumn.offeredTo` | `project_column_test.dart` |
| redix-api #196 R8: a value is what a project may hold more than once | `ColumnHolds.isValue` | `project_column_test.dart`: redix-api #196 R8 |
| Columns, read only, with «ثابت» on the five fixed columns, and the way in on the home with `manageStructure` (redix-api #196 R2, R7, D3, redix-app #126 R1, R2, AC-N03): **retired** 7 Dec 2026, the screen removed from the app (the owner: «remove التصنيفات الرئيسية البنود الاعمده from app»); the web shows them, redix-web-automation's `ColumnsTest` | | |
| Adding, opening, changing, dragging and removing a column, a list's choices, the facts not offered twice, what a removal takes, and a finished project's gray button (redix-api #107 R2, #196 R2, D3, D4, D6, G2 to G4): **retired** 6 Dec 2026 on the phone (redix-app #126 D1); the web does them, redix-web-automation's `ColumnsTest` | | |
| Column sets, a set's columns, the project's lists and a table's own columns (redix-api #193 R9, R11, R46, R51 to R59, AC-41.2, AC-41.3, AC-41.5): **retired** 6 Dec 2026 (redix-api #196), read the rows above | | |

Add entry draws the columns in the real app on CI in `patrol_test/entries/add_purchase_test.dart`.

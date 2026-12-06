[Documentation](../README.md) › UC-013

# UC-013: Manage columns

**What it is for:** deciding what an entry asks and what a report prints, without a code change (FR-41). A project keeps one list of columns of its own, in one order, and each table ticks the ones it asks (redix-api #196 R2, R3).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance. A finished project shows them with nothing to change.
**Issue:** redix-app #32 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; the API side is redix-api's [UC-013](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-013-item-columns.md).

## Screens

The project's settings on its home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Columns | `HomeScreen.columnsKey(id)` | Opens the screen below; shown with `manageStructure` |

[Columns](../guide/columns.md), `ColumnsScreen` at `/projects/:projectId/columns`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `ColumnsScreen.hintKey` | Says dragging sets the order of every table, of Add entry and of the reports (D3) |
| New column | `ColumnsScreen.addKey` | Opens the column dialog; gray when nothing may change |
| A column | `ColumnsScreen.rowKey(id)`, `nameKey(id)`, `detailsKey(id)` | Its name, then what it holds, a list's choices, whether reports print it and how many tables tick it; a tap opens it |
| Fixed | `ColumnsScreen.fixedKey(id)` | On the five fixed columns, which do not swipe (R7) |
| Its handle | `ColumnsScreen.handleKey(id)` | Drags it |
| Its swipe | `ColumnsScreen.rowKey(id).swipe` | Asks in its row what goes with it (`ProjectColumns.useOf`, G3), then removes it from every table |

The column dialog, `ColumnDialog`:

| Element | `Key` | Does |
| --- | --- | --- |
| Name | `ColumnDialog.nameKey` | One name in every table that ticks it (D5) |
| The tables it reaches | `ColumnDialog.usedByKey` | On a column a table ticks: which tables a change reaches (G2) |
| What it holds | `ColumnDialog.holdsKey`, `holdsOptionKey(holds)` | Chosen on a new column alone, the facts the project holds a column of left out (G4); said, not chosen, afterwards (D6) |
| Its choices | `ColumnDialog.choicesKey`, `choiceKey(at)`, `choiceNameKey(at)`, `choiceHandleKey(at)`, `choiceOfferedKey(at)`, `choiceRemoveKey(at)`, `addChoiceKey` | A list column's: named, dragged, a held one stopped and offered again, a new one taken away before it is saved (D4) |
| In reports | `ColumnDialog.reportsKey` | Locked on for a fixed column (R7) |

Save, Cancel and why refused are `ChangeDialog`'s; a list not read, and Try again, are `ApiListBody`'s. Which columns a table ticks, and which it requires, is asked in the table's dialog ([UC-012](UC-012-categories-and-items.md)).

## API calls

`ProjectColumns`, an `ApiList`, calls the column endpoints of redix-api's UC-013; a table's ticks go with the table's own calls in UC-012.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| redix-api #196 R2, D3: Columns opens on the project's columns in their one order | `ColumnsScreen`, `ProjectColumns` | `columns_test.dart`: redix-api #196 R2, D3 |
| A row says what the column holds, a list with its choices, whether reports print it and how many tables tick it | `ColumnsScreen`, `ProjectColumn` | `columns_test.dart`: UC-013: a row says |
| redix-api #196 R7: the five fixed columns are marked fixed and never swiped away; any other swipes | `ColumnHolds.isFixed`, `ColumnsScreen` | `columns_test.dart`: redix-api #196 R7, twice; `project_column_test.dart`: redix-api #196 R7, R8 |
| redix-api #196 R2: New column sends its name, what it holds and whether reports print it, and it joins the list | `ColumnDialog`, `ProjectColumns.add` | `columns_test.dart`: redix-api #196 R2: New column |
| redix-api #196 G4: a fact the project holds a column of is not offered again; every value always is | `ProjectColumns.holdsTaken` | `columns_test.dart`: redix-api #196 G4 |
| redix-api #196 D4: a list column keeps its choices in order, each renamed, stopped and offered again, never deleted; a new one's empty choices are left out | `ColumnDialog`, `ProjectColumns.edit`, `ProjectColumns.moveChoices` | `columns_test.dart`: redix-api #196 D4, twice; `project_column_test.dart`: redix-api #193 D4 |
| redix-api #196 D6, G2: a column opens with its name and the tables a change reaches; what it holds is said, never chosen again | `ColumnDialog` | `columns_test.dart`: redix-api #196 D6, G2; G2: a column no table ticks |
| redix-api #196 G3: before a column goes its row says how many tables and entries lose its value, or that a fact stays on its entries; a short swipe removes nothing | `ProjectColumns.useOf`, `ProjectColumns.delete`, `SwipeToRemove` | `columns_test.dart`: redix-api #196 G3, four tests; a column whose use the API could not count; a refused removal |
| redix-api #196 D3: dragging a column sends the new order | `ProjectColumns.move` | `columns_test.dart`: redix-api #196 D3 |
| A refused column stays in its dialog, with why; redix-api #107 R2: a name the naming rule refuses is refused before anything is sent | `ChangeDialog`, `ProjectColumns` | `columns_test.dart`: a refused column; redix-api #107 R2 |
| A value is taken as its column holds it: a number or money not below zero with at most two decimals, a text of at most the API's `columnValueMaxLength` | `ProjectColumn.accepts` | `project_column_test.dart` |
| A finished project shows its columns with nothing to change | `Project.mayChangeStructure` | `columns_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |
| Column sets, a set's columns, the project's lists and a table's own columns (redix-api #193 R9, R11, R46, R51 to R59, AC-41.2, AC-41.3, AC-41.5): **retired** 6 Dec 2026 (redix-api #196), read the rows above | | |

The real app and API run it together on a real phone in `patrol_test/structure/columns_test.dart`, which takes the guide's pictures.

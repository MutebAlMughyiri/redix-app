[Documentation](../README.md) › UC-013

# UC-013: Manage columns

**What it is for:** changing what an entry is asked, and what its table prints, without a code change (FR-41): a project's column sets, each set's columns, and its lists of choices (redix-api #193 R7 to R11).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance. A finished project shows them with nothing to change.
**Issue:** redix-app #32 and redix-api #193 "Templates and columns: their logic reviewed against what the owner needs, then refactored"; the API side is redix-api #31.

## Screens

The project's settings on its home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Column sets, Lists | `HomeScreen.columnSetsKey(id)`, `listsKey(id)` | Open the screens below; shown with `manageStructure` |

[Column sets and lists](../guide/columns.md), one screen, `NamedListScreen`, at `/projects/:projectId/column-sets` and `/projects/:projectId/lists`, whose keys start with `kind`, `columnSets` or `lists`:

| Element | `Key` | Does |
| --- | --- | --- |
| New set, New list | `NamedListScreen.addKey(kind)` | Opens the name dialog; a new list's asks its choices too, `NewListDialog.choiceKey(at)`, `anotherKey` (R53) |
| One of them | `NamedListScreen.rowKey(kind, id)` | Its name, and how many columns it has and tables use it, or its choices; a tap opens it |
| Its menu | `NamedListScreen.menuKey(kind, id)`, `renameKey(kind)` | Rename |
| Its swipe | `NamedListScreen.rowKey(kind, id).swipe` | Deletes one nothing uses, once confirmed in its row; one in use comes back and says why |

A set's columns, `SetColumnsScreen` at `/projects/:projectId/column-sets/:setId`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `SetColumnsScreen.hintKey` | Says dragging sets the order |
| How many tables use it | `SetColumnsScreen.usedByKey` | Shown while a table does (R59) |
| A column | `SetColumnsScreen.rowKey(id)`, `nameKey(id)`, `detailsKey(id)` | Its name and what it holds; a tap renames it (`OneFieldDialog`) |
| Required, In reports | `SetColumnsScreen.requiredKey(id)`, `reportsKey(id)` | One tap each, kept at once (R56) |
| Fixed | `SetColumnsScreen.chipKey(id)` | On the date, the movement type, the account and the amount, which have neither switch and do not swipe (R7, R47, R60) |
| Its handle | `SetColumnsScreen.handleKey(id)` | Drags it |
| What adds a column | `SetColumnsScreen.addersTitleKey`, `partsKey`, `valuesKey`, `listsKey`, `addKey(value)` | A part of the entry or one of the project's lists by one tap, gray once the set has it; a value asks its name, and a new list its name and its choices (R51, R52, R53) |
| The table as printed | `SetColumnsScreen.printedTitleKey`, `printedKey`, `printedHeadKey(id)`, `printedCellKey(movement, id)` | An amount added and one taken out (R55) |
| Its swipe | `SetColumnsScreen.rowKey(id).swipe` | Any other column: asks, in its row, what goes with it (`Columns.useOf`, G1), then deletes it |

A list's choices, `ListChoicesScreen` at `/projects/:projectId/lists/:listId`:

| Element | `Key` | Does |
| --- | --- | --- |
| New choice | `ListChoicesScreen.addKey` | Opens its dialog |
| A choice | `ListChoicesScreen.rowKey(id)`, its handle `handleKey(id)` | Its name, and Stopped once it is; dragged into the order an entry offers them |
| Its menu | `ListChoicesScreen.menuKey(id)` | Edit `editKey`, and whichever applies of Stop `stopKey` and Offer again `offerKey` (D4) |
| A list with none | `ListChoicesScreen.emptyKey` | |

Save, Cancel and why refused, in a dialog, are `ChangeDialog`'s; a list not read, and Try again, are `ApiListBody`'s.

## API calls

`ColumnSets` and `ProjectLists`, each a `NamedList`, and `Columns` call everything in redix-api's [UC-013](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-013-item-columns.md).

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| redix-api #193 R9, R11: sets and lists are added, renamed, and deleted by a swipe when nothing uses them; one in use stays and says why; a name taken stays in its dialog | `NamedList`, `NamedListScreen` | `named_lists_test.dart`: it shows every one of the project; a new one joins; one nothing uses; one in use; a name taken already |
| A set says how many columns it has and tables use it, a list its choices (R9, R14) | `NamedRow.lineIn` | `named_lists_test.dart`: redix-api #193 R9; R14 |
| redix-api #193 R49: a choice is its name alone; D4: one is stopped, says so, and is offered again | `ProjectLists.renameChoice`, `ProjectLists.offerChoice` | `named_lists_test.dart`: redix-api #193 R49; D4 |
| redix-api #193 R53: a new list is asked its choices with its name, the empty ones left out; made where its column is added, it is kept with it or not at all | `NewListDialog`, `NamedList.add`, `Columns.addList` | `named_lists_test.dart`, `set_columns_test.dart`: redix-api #193 R53 |
| AC-41.5: a set opens on its columns, in order, each saying what it holds | `SetColumnsScreen`, `ColumnRow` | `set_columns_test.dart`: AC-41.5; a row says; what each column holds has a word |
| AC-41.2, R7, R47, R60: the date, the movement type, the account and the amount are fixed: renamed and dragged, never deleted, made optional or left out of the reports; every other column swipes | `ColumnRow`, `ColumnHolds.isFixed` | `set_columns_test.dart`: AC-41.2; redix-api #193 R7; `set_column_test.dart` |
| AC-41.1, R51, R52: one tap adds a part of the entry with its name ready, or a list of the project, each once; a value asks its name | `ColumnAdders`, `Columns.add` | `set_columns_test.dart`: redix-api #193 R51, twice; AC-41.1; R53 |
| R55, R59: the page shows the table as a report prints it, and how many tables use the set | `PrintedColumns`, `SetColumnsScreen` | `set_columns_test.dart`: R55; R59 |
| R56: required and in reports are one tap on the row, each kept at once; a refused one stays as it was | `ColumnRow`, `Columns` | `set_columns_test.dart`: R56; a refused switch |
| R46, R57, R58: a set is made where a table is asked its columns, named after the table, else its item; its columns open, and on coming back it is chosen and what was typed stays | `SetChoice` | `categories_test.dart`: a new column set where a table asks its columns |
| What a column holds never changes | `ColumnRow`, which renames alone | `set_columns_test.dart`: redix-api #193 R7: every column is renamed |
| G1: before a value's column goes the row names how many tables and entries lose it; a fact's says its entries keep it | `Columns.useOf`, `SwipeToRemove` | `set_columns_test.dart`: redix-api #193 R7, G1, twice; a column whose use the API could not count |
| A refused column stays in its dialog, with why; redix-api #107 R2: a name the naming rule refuses is refused before anything is sent | `ChangeDialog`, `Columns`, `NamedList` | `set_columns_test.dart`: a refused column; `named_lists_test.dart`: the API's word |
| Dragging sends the new order | `Columns.move`, `ProjectLists.moveChoice` | `set_columns_test.dart`, `named_lists_test.dart`: dragging |
| A value is taken as its column holds it: a number or money not below zero with at most two decimals, a text of at most the API's `columnValueMaxLength` | `SetColumn.accepts` | `set_column_test.dart` |
| A finished project shows them with nothing to change | `Project.mayChangeStructure` | `set_columns_test.dart`, `named_lists_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |

The real app and API run it together on a real phone in `patrol_test/structure/named_lists_test.dart` and `set_columns_test.dart`, which take the guide's pictures.

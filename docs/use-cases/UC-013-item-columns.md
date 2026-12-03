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
| New set, New list | `NamedListScreen.addKey(kind)` | Opens the name dialog |
| One of them | `NamedListScreen.rowKey(kind, id)` | Its name, and how many columns it has and tables use it, or its choices; a tap opens it |
| Its menu | `NamedListScreen.menuKey(kind, id)`, `renameKey(kind)` | Rename |
| Its swipe | `NamedListScreen.rowKey(kind, id).swipe` | Deletes one nothing uses, once confirmed in its row; one in use comes back and says why |

A set's columns, `SetColumnsScreen` at `/projects/:projectId/column-sets/:setId`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `SetColumnsScreen.hintKey` | Says dragging sets the order |
| Add column | `SetColumnsScreen.addKey` | Opens the Add column dialog |
| A column | `SetColumnsScreen.rowKey(id)`, `nameKey(id)`, `detailsKey(id)` | Its name, what it holds, required or optional, in reports |
| Fixed | `SetColumnsScreen.chipKey(id)` | On the date and the amount, which do not swipe (R7) |
| Its handle | `SetColumnsScreen.handleKey(id)` | Drags it |
| Its menu | `SetColumnsScreen.menuKey(id)`, `editKey(id)` | Edit column |
| Its swipe | `SetColumnsScreen.rowKey(id).swipe` | Any other column: asks, in its row, what goes with it (`Columns.useOf`, G1), then deletes it |
| The name, in a dialog | `SetColumnsScreen.columnNameKey` | |
| What it holds, in Add column | `SetColumnsScreen.holdsKey`, `holdsGroupKey(wordKey)`, `holdsOptionKey(value)` | Values, the project's lists, and facts of the entry; a fact the set holds already is gray, and `holdsTakenKey` says why |
| Its choices, in Edit column | `SetColumnsScreen.choicesKey` | A list's, each with its sign |
| Fixed, in Edit column | `SetColumnsScreen.fixedColumnKey` | Says the date and the amount stay |
| Required, Shown in reports | `SetColumnsScreen.requiredKey`, `showInReportsKey` | Off and on for a new column |

A list's choices, `ListChoicesScreen` at `/projects/:projectId/lists/:listId`:

| Element | `Key` | Does |
| --- | --- | --- |
| New choice | `ListChoicesScreen.addKey` | Opens its dialog |
| A choice | `ListChoicesScreen.rowKey(id)`, its handle `handleKey(id)` | Its name and the sign it gives the amount, or Stopped; dragged into the order an entry offers them |
| Its menu | `ListChoicesScreen.menuKey(id)` | Edit `editKey`, and whichever applies of Stop `stopKey` and Offer again `offerKey` (D4) |
| The sign, in its dialog | `ListChoicesScreen.signKey(sign)` | None, adds, or takes |
| A list with none | `ListChoicesScreen.emptyKey` | |

Save, Cancel and why refused, in a dialog, are `ChangeDialog`'s; a list not read, and Try again, are `ApiListBody`'s.

## API calls

`ColumnSets` and `ProjectLists`, each a `NamedList`, and `Columns` call everything in redix-api's [UC-013](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-013-item-columns.md).

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| redix-api #193 R9, R11: sets and lists are added, renamed, and deleted by a swipe when nothing uses them; one in use stays and says why; a name taken stays in its dialog | `NamedList`, `NamedListScreen` | `named_lists_test.dart`: it shows every one of the project; a new one joins; one nothing uses; one in use; a name taken already |
| A set says how many columns it has and tables use it, a list its choices (R9, R14) | `NamedRow.lineIn` | `named_lists_test.dart`: redix-api #193 R9; R14 |
| R16: a choice gives no sign unless one is chosen; D4: one is stopped, says so, and is offered again; G4: a sign two lists of one set would give is refused, naming the set | `ChoiceDialog`, `ProjectLists.offerChoice`, `ProjectLists.refusedSet` | `named_lists_test.dart`: R16; D4; G4 |
| AC-41.5: a set opens on its columns, in order, each saying what it holds | `SetColumnsScreen`, `ColumnRow` | `set_columns_test.dart`: AC-41.5; a row says; what each column holds has a word |
| AC-41.2, R7: the date and the amount are fixed: renamed and dragged, never deleted or made optional; every other column swipes | `ColumnRow`, `EditColumnDialog`, `ColumnHolds.isFixed` | `set_columns_test.dart`: AC-41.2; redix-api #193 R7; `set_column_test.dart` |
| AC-41.1, R3, R8: a column is added to the set with what was chosen: a value, one of the project's lists, or a fact of the entry, which a set holds once | `AddColumnDialog`, `Columns.add`, `Columns.holdFact` | `set_columns_test.dart`: AC-41.1; redix-api #193 R3, R14; R8 |
| What a column holds never changes | `EditColumnDialog` | `set_columns_test.dart`: another column changes what entry asks |
| G1: before a value's column goes the row names how many tables and entries lose it; a fact's says its entries keep it, and the account's that new entries move no money | `Columns.useOf`, `SwipeToRemove` | `set_columns_test.dart`: redix-api #193 R7, G1, twice; a column whose use the API could not count |
| A refused column stays in its dialog, with why; redix-api #107 R2: a name the naming rule refuses is refused before anything is sent | `ChangeDialog`, `Columns`, `NamedList` | `set_columns_test.dart`: a refused column; `named_lists_test.dart`: the API's word |
| Dragging sends the new order | `Columns.move`, `ProjectLists.moveChoice` | `set_columns_test.dart`, `named_lists_test.dart`: dragging |
| A value is taken as its column holds it: a number or money not below zero with at most two decimals, a text of at most the API's `columnValueMaxLength` | `SetColumn.accepts` | `set_column_test.dart` |
| A finished project shows them with nothing to change | `Project.mayChangeStructure` | `set_columns_test.dart`, `named_lists_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |

The real app and API run it together on a real phone in `patrol_test/structure/named_lists_test.dart` and `set_columns_test.dart`, which take the guide's pictures.

[Documentation](../README.md) › UC-012

# UC-012: Manage categories and items

**What it is for:** shaping what a project's entries are recorded against: its main categories, its items and each item's tables (FR-05, FR-38, FR-39). An item is a sheet: of expenses or of revenue, standing alone or in a main category of its side, and holding tables, each with its name and the project's columns it ticks (redix-api #193 R18 to R25, #196 R3). «رأس المال» is one such item, of revenue, with a table for each partner (R33).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance. The way in follows that permission, and the app names no role.
**Issue:** redix-app #31 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; the API side is redix-api #30.

## Screens

The project's settings on its home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Main categories, Items | `HomeScreen.categoriesKey(id)`, `itemsKey(id)` | Open the screens below; shown with `manageStructure` (redix-api #196 R1) |

[Main categories](../guide/categories.md), `CategoriesScreen` at `/projects/:projectId/categories`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `CategoriesScreen.hintKey` | Says dragging sets the order of the report |
| A side's title | `CategoriesScreen.sideTitleKey(isRevenue: …)` | Expenses, then revenue: each its lines in the order its summary lists them |
| A side with none | `CategoriesScreen.emptySideKey(isRevenue: …)` | |
| New category | `CategoriesScreen.addCategoryKey` | Opens the name dialog, with the side it is of, which never changes |
| A main category | `CategoriesScreen.cardKey(id)`, `categoryTileKey(id)`, `categoryNameKey(id)` | Its name; none shows its items (redix-api #196 R4) |
| How many items, or Disabled | `CategoriesScreen.categoryDetailsKey(id)` | |
| Its handle | `CategoriesScreen.categoryHandleKey(id)` | Drags it |
| Its menu | `CategoriesScreen.categoryMenuKey(id)` | Rename `renameCategoryKey(id)`, and whichever applies of Disable `disableCategoryKey(id)` and Enable `enableCategoryKey(id)` |
| Its swipe | `CategoriesScreen.cardKey(id).swipe` | Deletes a category with no item; one with items comes back and says why |
| An item standing alone | `CategoriesScreen.itemKey(id)` | A line of its side, with its menu, never swiped away |

[Items](../guide/categories.md#items), `ItemsScreen` at `/projects/:projectId/items`:

| Element | `Key` | Does |
| --- | --- | --- |
| New item | `ItemsScreen.addKey` | Opens the New item dialog; gray when nothing may change |
| A side's title | `ItemsScreen.sideTitleKey(isRevenue: …)`, `emptySideKey(isRevenue: …)` | |
| A main category's name | `ItemsScreen.groupNameKey(id)`, `noItemsKey(id)` | Its items under it, in the report's order; those standing alone last, under `groupNameKey('alone.{isRevenue}')` |
| An item | `ItemsScreen.itemKey(id)`, `CategoriesScreen.itemNameKey(id)`, `itemDetailsKey(id)` | Its name and how many tables it has, or Disabled |
| Its handle | `CategoriesScreen.itemHandleKey(id)` | Drags it among its main category's; one standing alone has none (G12) |
| Its menu | `CategoriesScreen.itemMenuKey(id)` | Rename `renameItemKey`, Tables `tablesKey`, Change side `changeSideKey`, Main category `moveItemKey`, the percentage of each table `tablePercentagesKey`, Disable `disableItemKey` or Enable `enableItemKey`; hidden when nothing may change |
| A table's chip | `ItemsScreen.chipKey(id)` | Opens the table dialog; a contract's is named by its contractor, gray without `manageSettings` (D29) |
| New table | `ItemsScreen.newTableKey(id)` | Opens the table dialog on a new table of the item |
| The name, in New item | `OneFieldDialog.fieldKey` | |
| The side and the main category, in New item | `CategoriesScreen.sideChoiceKey`, `sideKey(isRevenue: …)`, `categoryChoiceKey`, `categoryOptionKey(id)` | The categories of its side, and none; a side changed starts it alone again (G12) |

The table dialog, `TableDialog`:

| Element | `Key` | Does |
| --- | --- | --- |
| Name | `TableDialog.nameKey` | Empty shows the item's name (R30) |
| Contract | `TableDialog.contractKey` | An expense item's only (G25); gray without `manageSettings` (D29) |
| The contractor, value and open value | `TableDialog.contractorKey`, `valueKey`, `openValueKey` | A contract's |
| The columns | `TableDialog.columnsKey`, `columnKey(id)`, `inTableKey(id)`, `requiredKey(id)` | Every column of the project in its one order, each ticked in the table or not, and required or not; the five fixed ones ticked and locked, the four besides the description required (R7, R8); a new table starts on the columns the API offers it (G10, G11) |
| A column missing | `TableDialog.missingColumnKey` | Opens Columns ([UC-013](UC-013-item-columns.md)) |

[Tables](../guide/categories.md#tables), `ItemTablesScreen` at `/projects/:projectId/items/:itemId/tables`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `ItemTablesScreen.hintKey` | Says the order is the sheet's |
| Add table | `ItemTablesScreen.addKey` | Opens the table dialog; gray when nothing may change |
| A table | `ItemTablesScreen.rowKey(id)`, `tableNameKey(id)`, `detailsKey(id)` | Every table the item's sheet prints, contracts among them, with how many entries it holds, or what remains of a contract |
| Handle | `ItemTablesScreen.handleKey(id)` | Drags the table; the order is the sheet's |
| Its menu | `ItemTablesScreen.menuKey(id)` | Edit `editKey`, which opens the table dialog; gray on a contract without `manageSettings` (D29) |
| Its swipe | `ItemTablesScreen.rowKey(id).swipe` | Removes it (redix-api #102, #119); one holding entries comes back and says why (G16); a contract swipes only for whoever holds `manageSettings` |

Save, Cancel and why refused, in a dialog, are `ChangeDialog`'s; a list not read, and Try again, are `ApiListBody`'s.

## API calls

`Categories`, an `ApiList`, and `ItemTables` call everything in redix-api's [UC-012](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-012-categories-and-items.md) except `GET .../categories/offered`, which the entry use cases call; New table first reads `GET .../items/{itemId}/tables/new`.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| The way in follows `manageStructure` | `ProjectSettingsCard`, `Permission.manageStructure` | `categories_test.dart`: without the permission there is no way in |
| redix-api #196 R4: main categories show in order with how many items each holds, and no item of theirs | `CategoryCard` | `categories_test.dart`: redix-api #196 R4 |
| redix-api #193 R19: the expenses come first and the revenue after them, each side's lines in the order of its summary; an item standing alone is a row of its side | `CategoriesScreen`, `Categories.ofSide` | `categories_test.dart`: redix-api #193 R19, four tests |
| A new category joins the list, of the side chosen; one with no item is deleted by a swipe, and one with items stays and says why | `AddCategoryDialog`, `Categories.deleteCategory`, `SwipeToRemove` | `categories_test.dart`: a new category joins the list; redix-api #193 R19 |
| A category is renamed, starting from its name, and disabled and enabled, and says so | `CategoryCard` | `categories_test.dart`: a category is renamed; a category is disabled; a refused disable |
| AC-39.1: dragging a line sends the order, and it stays where it was dropped; a refused or lost order goes back to what the API holds | `Categories.moveLine`, `ApiList.reorder` | `categories_test.dart`: AC-39.1; a refused order; an order lost; redix-api findings row 415 |
| redix-api #196 R5: Items shows each side's items under their main category in the report's order, those standing alone last, each with a chip per table, a contract's by its contractor, and how many it has | `ItemsScreen`, `ItemRow` | `items_test.dart`: redix-api #196 R5, twice; a main category with no item |
| redix-api #196 R1, G12: New item sends its name, its side and its main category, with no table; it stands alone unless a main category of its side is chosen | `AddItemDialog`, `CategoryChoice` | `items_test.dart`: redix-api #196 R1, twice |
| redix-api #193 R19: an item moves into another main category of its side, or stands alone | `ItemCategoryDialog`, `Categories.moveItemTo` | `items_test.dart`: redix-api #193 R19 |
| Dragging an item orders its main category; redix-api #196 G12: one standing alone has no handle there | `Categories.moveItem` | `items_test.dart`: dragging an item; redix-api #196 G12 |
| FR-38, redix-api #193 R21: an item's side changes from its menu, starting from the one it is on; one with entries keeps it and the dialog says why | `ChangeItemSideDialog`, `SideChoice`, `Categories.changeItemSide` | `categories_test.dart`: FR-38, redix-api #193 R21; `items_test.dart`: an item with entries keeps its side |
| AC-46.9: an item chooses whether its sheet calculates a percentage for each table | `Categories.setTablePercentages`, `CategoriesScreen.tablePercentagesKey` | `items_test.dart`: AC-46.9 |
| AC-05.3: an item has no delete, only Disable and Enable | `ItemRow` | `items_test.dart`: AC-05.3 |
| redix-api #107 R2: a category's, an item's or a table's name the naming rule refuses is refused before anything is sent, with the API's word | `Categories`, `ItemTables`, `isNamed` | `categories_test.dart`, `items_test.dart`, `table_dialog_test.dart`: redix-api #107 R2 |
| redix-api #196 G10, G11: New table starts on the columns the API offers a new table of its item | `TableDialog`, `ItemTables.newTicks` | `table_dialog_test.dart`: redix-api #196 G10, G11 |
| redix-api #196 R7, R8: the five fixed columns are in every table and locked there, the four besides the description required | `TypedTable`, `TableDialog` | `table_dialog_test.dart`: redix-api #196 R7, R8 |
| redix-api #196 R3, R8: a table ticks the project's columns, each required or not, sent in the project's order; a column out of the table is never required | `TypedTable`, `TableDialog`, `ItemTables.add`, `ItemTables.edit` | `table_dialog_test.dart`: redix-api #196 R3, R8; redix-api #196 R3, three tests |
| redix-api #196 G1: a value unticked from a table whose entries hold it is said first, and saved by a second Save; one no entry holds saves at once | `TableDialog`, `ProjectColumns.useOf` | `table_dialog_test.dart`: redix-api #196 G1, twice |
| redix-api #196 R3: a column missing is added on Columns, which the dialog opens | `TableDialog` | `table_dialog_test.dart`: a column missing |
| redix-api #193 R24, G25, D29: a table ticked «عقد» asks its contractor and value; the tick is an expense item's, gray without `manageSettings`; a value missing or zero is refused before anything is sent | `TableDialog`, `TypedTable` | `table_dialog_test.dart`: redix-api #193 R24, three tests; G25; D29; `item_tables_test.dart`: D30 |
| redix-api #193 R30: a table without a name shows its item's | `TypedTable`, `ItemTables` | `table_dialog_test.dart`, `item_tables_test.dart`: redix-api #193 R30 |
| AC-46.8, redix-api #193 R22, R30, R32: an item lists every table its sheet prints, each with its entries, a contract with what remains of it | `ItemTablesScreen`, `ItemTable.lineIn` | `item_tables_test.dart`: AC-46.8, redix-api #193 R22 |
| A table added here is offered in إضافة قيد as its table and sheet, and takes a purchase | `ItemTablesScreen`, `EntryTable.label` | `item_tables_test.dart`: a table added here |
| AC-46.8: dragging a table sends the order of every table and stays; a refused order goes back and says why | `ItemTables.move`, `ApiList.reorder` | `item_tables_test.dart`: AC-46.8: dragging; a refused order of tables |
| redix-api #102, #119, #193 G16: a table is removed by a swipe; one holding entries comes back and the refusal says why | `ItemTables.delete`, `SwipeToRemove` | `item_tables_test.dart`: redix-api #102; redix-api #193 G16 |
| A finished project shows its structure with nothing to change (AC-04.1) | `Project.mayChangeStructure` | `categories_test.dart`, `items_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |
| A category opening to its items, Add item in a category, the tables asked in Add item and a table's own columns (redix-api #193 R22, R23, AC-41.3): **retired** 6 Dec 2026 (redix-api #196 R1, R4), read the rows above | | |

The real app and API run it together on a real phone in `patrol_test/structure/categories_test.dart`, `items_test.dart` and `item_tables_test.dart`, which take the guide's pictures.

## Left to later use cases

| What | Use case |
| --- | --- |
| AC-05.1 on the phone: an item added is offered at entry; which tables an entry may take is the API's offer (redix-api UC-022, UC-027) | `TablePicker` | `add_entry_test.dart`: AC-05.1 |

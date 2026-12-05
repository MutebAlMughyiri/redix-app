[Documentation](../README.md) › UC-012

# UC-012: Manage categories and items

**What it is for:** shaping what a project's entries are recorded against: its main categories, its items and each item's tables (FR-05, FR-38, FR-39). An item is a sheet: of expenses or of revenue, standing alone or in a main category of its side, and holding tables, each with its name and its columns (redix-api #193 R18 to R25). «رأس المال» is one such item, of revenue, with a table for each partner (R33).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance. The way in follows that permission, and the app names no role.
**Issue:** redix-app #31 and redix-api #193 "Templates and columns: their logic reviewed against what the owner needs, then refactored"; the API side is redix-api #30.

## Screens

The project's home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Categories and items | `HomeScreen.categoriesKey(id)` | Opens the screen below; shown with `manageStructure` |

[Categories and items](../guide/categories.md), `CategoriesScreen` at `/projects/:projectId/categories`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `CategoriesScreen.hintKey` | Says dragging sets the order of the report |
| A side's title | `CategoriesScreen.sideTitleKey(isRevenue: …)` | Expenses, then revenue: each its lines in the order its summary lists them |
| A side with none | `CategoriesScreen.emptySideKey(isRevenue: …)` | |
| New category | `CategoriesScreen.addCategoryKey` | Opens the name dialog, with the side it is of, which never changes |
| Add item | `CategoriesScreen.addStandingItemKey` | Opens the Add item dialog for an item standing alone, its side chosen |
| A category | `CategoriesScreen.cardKey(id)`, `categoryTileKey(id)` | Opens and closes to show its items |
| Its handle | `CategoriesScreen.categoryHandleKey(id)` | Drags it |
| Its name | `CategoriesScreen.categoryNameKey(id)` | |
| How many items, or Disabled | `CategoriesScreen.categoryDetailsKey(id)` | |
| Add item, in a category | `CategoriesScreen.addItemKey(id)` | Opens the Add item dialog, of the category's side |
| Its menu | `CategoriesScreen.categoryMenuKey(id)` | Rename `renameCategoryKey(id)`, and whichever applies of Disable `disableCategoryKey(id)` and Enable `enableCategoryKey(id)` |
| Its swipe | `CategoriesScreen.cardKey(id).swipe` | Deletes a category with no item; one with items comes back and says why |
| No items yet | `CategoriesScreen.noItemsKey(id)` | |
| An item | `CategoriesScreen.itemKey(id)` | In its category, or a line of its side when it stands alone |
| Its handle | `CategoriesScreen.itemHandleKey(id)` | Drags it inside its category, or among the lines of its side |
| Its name | `CategoriesScreen.itemNameKey(id)` | |
| How many tables it has, or Disabled | `CategoriesScreen.itemDetailsKey(id)` | |
| Its menu | `CategoriesScreen.itemMenuKey(id)` | Rename `renameItemKey`, Tables `tablesKey`, Change side `changeSideKey`, Main category `moveItemKey`, the percentage of each table `tablePercentagesKey`, Disable `disableItemKey` or Enable `enableItemKey`; hidden when nothing may change |
| The name, in a dialog | `OneFieldDialog.fieldKey` | |
| The side, in New category and Add item | `CategoriesScreen.sideChoiceKey`, `sideKey(isRevenue: …)` | Not asked in a category, which has its own |
| The tables, in Add item | `CategoriesScreen.tablesHeadingKey`, `newTableKey(at)`, `addTableKey`, `removeTableKey(at)` | One to begin with; the fields of each are below |
| The contract tick, in a table | `TableFields.contractKey(at)` | An expense item's only (G25); gray without `manageSettings` (D29) |
| The name, in a table | `TableFields.nameKey(at)` | Empty shows the item's name (R30) |
| The contractor, value and open value, in a contract | `TableFields.contractorKey(at)`, `valueKey(at)`, `openValueKey(at)` | In place of the name |
| The columns, in a table | `TableFields.setKey(at)`, `setOptionKey(at, id)` | Those the newest table of its kind uses, unless changed (D25); `SetChoice.addKeyOf` makes a new set there (redix-api #193 R46) |
| The category, in Main category | `CategoriesScreen.categoryChoiceKey`, `categoryOptionKey(id)` | The categories of its side, and none |
| Save, Cancel, in a dialog | `ChangeDialog.saveKey`, `ChangeDialog.cancelKey` | |
| Why refused, in a dialog | `ChangeDialog.messageKey` | |
| The list's states | `ApiListBody.messageKey`, `retryKey`, `emptyKey` | Could not read, and Try again; no categories |

[Tables](../guide/categories.md#tables), `ItemTablesScreen` at `/projects/:projectId/items/:itemId/tables`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `ItemTablesScreen.hintKey` | Says the order is the sheet's |
| Add table | `ItemTablesScreen.addKey` | Opens the table dialog, with the fields above; gray when nothing may change |
| A table | `ItemTablesScreen.rowKey(id)`, `tableNameKey(id)` | Every table the item's sheet prints, contracts among them |
| What it holds | `ItemTablesScreen.detailsKey(id)` | How many entries, or what remains of a contract, and its set's name |
| Handle | `ItemTablesScreen.handleKey(id)` | Drags the table; the order is the sheet's |
| Its menu | `ItemTablesScreen.menuKey(id)` | Set up the columns `columnsKey`, which opens [its columns](UC-013-item-columns.md), Edit `editKey` and its own columns `ownColumnsKey`; Edit of a contract is gray without `manageSettings` (D29) |
| Its swipe | `ItemTablesScreen.rowKey(id).swipe` | Swiped from its end toward its start, it is removed once confirmed in its row (redix-api #119); one holding entries comes back and the refusal says why (G16); a contract swipes only for whoever holds `manageSettings` |

## API calls

`Categories`, an `ApiList`, calls everything in redix-api's [UC-012](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-012-categories-and-items.md) except `GET .../categories/offered`, which the entry use cases call.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| The way in follows `manageStructure` | `ProjectSettingsCard`, `Permission.manageStructure` | `categories_test.dart`: without the permission there is no way in |
| Categories show in order, each with how many items it holds | `CategoryCard` | `categories_test.dart`: categories show in order |
| redix-api #193 R22: an item shows how many tables it has | `Item.tables`, `ItemRow` | `categories_test.dart`: redix-api #193 R22: a category opens to its items |
| redix-api #193 R18, R19: the expenses come first and the revenue after them, each side's lines in the order of its summary, categories and items standing alone among them | `CategoriesScreen`, `Categories.ofSide` | `categories_test.dart`: redix-api #193 R19: the expenses come first; an item standing alone is a row of its side |
| redix-api #193 R19: a new category is of the side chosen; one with no item is deleted by a swipe, and one with items stays and says why | `AddCategoryDialog`, `Categories.deleteCategory`, `SwipeToRemove` | `categories_test.dart`: a new category is of the side chosen; a category with no item is deleted |
| redix-api #193 R18, R19: an item is added standing alone, on the side chosen, or in a category, of its side | `AddItemDialog` | `categories_test.dart`: an item is added standing alone; an item added in a category is of its side |
| redix-api #193 R19: an item moves into another category of its side, or stands alone | `ItemCategoryDialog`, `Categories.moveItemTo` | `categories_test.dart`: an item moves into another category |
| redix-api #193 R21, R22, R23, D25: an item is added with its side and any number of tables, each with its name and its columns, those of the newest table of its kind offered first | `AddItemDialog`, `TableFields`, `TypedTable.first` | `categories_test.dart`: redix-api #193 R21; R22, R23 |
| redix-api #193 R24, G25, D29: a table ticked «عقد» asks its contractor and value; the tick is an expense item's, gray without `manageSettings`; a value missing or zero is refused before anything is sent | `TableFields`, `TypedTable` | `categories_test.dart`: redix-api #193 R24, four tests; D29, two tests; R19, G25 |
| redix-api #193 R30: a table without a name shows its item's | `TypedTable`, `ItemTables` | `categories_test.dart`: redix-api #193 R30 |
| AC-46.9: an item chooses whether its sheet calculates a percentage for each table | `Categories.setTablePercentages`, `CategoriesScreen.tablePercentagesKey` | `categories_test.dart`: AC-46.9 |
| AC-41.3, redix-api #193 R23: a table's menu opens its columns, and gives it columns of its own, a copy of its set under its name | `ItemTables.giveOwnColumns` | `categories_test.dart`: AC-41.3, redix-api #193 R23 |
| AC-39.1: dragging a line sends the order, and it stays where it was dropped | `Categories.moveLine`, `ApiList.reorder`, `SliverReorderableList` | `categories_test.dart`: AC-39.1 |
| Dragging an item orders its category | `Categories.moveItem` | `categories_test.dart`: dragging an item |
| A refused or lost order goes back to what the API holds | `ApiList.reorder` | `categories_test.dart`: a refused order; an order lost |
| AC-05.3: an item has no delete, only Disable and Enable | `ItemRow` | `categories_test.dart`: AC-05.3 |
| A category is disabled and enabled, and says so | `CategoryCard` | `categories_test.dart`: a category is disabled |
| A refused name stays in its dialog, with why | `ChangeDialog` | `categories_test.dart`: a refused name |
| redix-api #107 R2: a category's, an item's or a table's name the naming rule refuses is refused before anything is sent, with the API's word | `Categories`, `ItemTables`, `isNamed` | `categories_test.dart`: redix-api #107 R2 |
| AC-46.8, redix-api #193 R22, R23, R30, R32: an item lists every table its sheet prints, each with its entries and its columns, a contract with what remains of it | `ItemTablesScreen`, `ItemTable.lineIn` | `categories_test.dart`: AC-46.8, redix-api #193 R22 |
| redix-api #193 R22, R23: a table is added with its name and the columns offered first, and renamed on other columns | `TableDialog`, `ItemTables.add`, `edit` | `categories_test.dart`: redix-api #193 R22, R23: a table is added |
| A table added here is offered in إضافة قيد as its table and sheet, الجلاي (دفعات العظم), and takes a purchase | `ItemTablesScreen`, `EntryTable.label` | `categories_test.dart`: a table added here is offered in إضافة قيد |
| AC-46.8: dragging a table sends the order of every table and stays; a refused order goes back and says why | `ItemTables.move`, `ApiList.reorder` | `categories_test.dart`: AC-46.8: dragging a table; a refused order of tables |
| redix-api #119, #102, #193 G16: a table is removed by a swipe once confirmed in its row; one holding entries comes back and the refusal says why | `ItemTables.delete`, `SwipeToRemove` | `categories_test.dart`: redix-api #102: a table is removed; redix-api #193 G16 |
| FR-38, redix-api #193 R21: an item's side changes from its menu, starting from the one it is on; one with entries keeps it and the dialog says why | `ChangeItemSideDialog`, `SideChoice`, `Categories.changeItemSide` | `categories_test.dart`: FR-38, redix-api #193 R21; an item with entries keeps its side |
| A finished project shows its structure with nothing to change (AC-04.1) | `Project.mayChangeStructure` | `categories_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |

The real app and API run it together on a real phone in `patrol_test/structure/categories_test.dart`, `items_test.dart` and `item_tables_test.dart`, which take the guide's pictures.

## Left to later use cases

| What | Use case |
| --- | --- |
| AC-05.1 on the phone: an item added is offered at entry; which tables an entry may take is the API's offer (redix-api UC-022, UC-027) | `TablePicker` | `add_entry_test.dart`: AC-05.1 |

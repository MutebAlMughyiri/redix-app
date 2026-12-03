[Documentation](../README.md) › UC-012

# UC-012: Manage categories and items

**What it is for:** shaping what a project's entries are recorded against: its main categories, its items and the items' subgroups (FR-05, FR-38, FR-39). An item is of expenses or of revenue, stands alone or in a main category of its side, and shows in its side's summary by itself (redix-api #193 R18, R19).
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
| Its type, or Disabled | `CategoriesScreen.itemDetailsKey(id)` | |
| Its menu | `CategoriesScreen.itemMenuKey(id)` | Rename `renameItemKey`, Tables `tablesKey`, Change type `changeTypeKey`, Main category `moveItemKey`, Column sets `itemSetsKey`, the set of its tables and of its contracts by name, opening [its columns](UC-013-item-columns.md), `columnsKey(ofContracts: …)`, its own columns `ownColumnsKey(ofContracts: …)`, the percentage of each table `tablePercentagesKey`, Disable `disableItemKey` or Enable `enableItemKey` |
| The name, in a dialog | `NameDialog.nameKey` | |
| The side, in New category and Add item | `CategoriesScreen.sideChoiceKey`, `sideKey(isRevenue: …)` | Not asked in a category, which has its own |
| The type, in Add item and Change type | `CategoriesScreen.itemTypeKey(type)` | One choice per type of its side, each in full; Purchases + contractor payments unless changed |
| The sets, in Add item and Column sets | `CategoriesScreen.setKey(ofContracts: …)`, `setOptionKey(id, ofContracts: …)` | Those the newest item of the type uses, unless changed (G11); the contracts' only for a type that has them |
| The category, in Main category | `CategoriesScreen.categoryChoiceKey`, `categoryOptionKey(id)` | The categories of its side, and none |
| Save, Cancel, in a dialog | `ChangeDialog.saveKey`, `ChangeDialog.cancelKey` | |
| Why refused, in a dialog | `ChangeDialog.messageKey` | |
| The list's states | `ApiListBody.messageKey`, `retryKey`, `emptyKey` | Could not read, and Try again; no categories |

[Tables](../guide/categories.md#tables), `ItemTablesScreen` at `/projects/:projectId/items/:itemId/tables`:

| Element | `Key` | Does |
| --- | --- | --- |
| Hint | `ItemTablesScreen.hintKey` | Says the order is the sheet's |
| Add subgroup | `ItemTablesScreen.addKey` | Opens the name dialog; shown only on an item that takes purchases, since a sub-table holds purchases |
| A table | `ItemTablesScreen.rowKey(id)`, `tableNameKey(id)` | Every table the item's sheet prints: its general one, its subgroups and its contracts |
| What it prints | `ItemTablesScreen.detailsKey(id)` | Its kind and how many entries it holds |
| Handle | `ItemTablesScreen.handleKey(id)` | Drags the table; the order is the sheet's |
| Rename | `ItemTablesScreen.renameKey(id)` | A subgroup only; opens the name dialog |
| A subgroup's swipe | `ItemTablesScreen.rowKey(id).swipe` | A named subgroup only: swiped from its end toward its start, it is removed once confirmed in its row (redix-api #119); one that entries use comes back and the refusal says why (redix-api #102) |

## API calls

`Categories`, an `ApiList`, calls everything in redix-api's [UC-012](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-012-categories-and-items.md) except `GET .../categories/offered`, which the entry use cases call.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| The way in follows `manageStructure` | `ProjectSettingsCard`, `Permission.manageStructure` | `categories_test.dart`: without the permission there is no way in |
| Categories show in order, each with how many items it holds | `CategoryCard` | `categories_test.dart`: categories show in order |
| An item shows its type | `Item.type`, `ItemRow` | `categories_test.dart`: a category opens to its items |
| redix-api #193 R18, R19: the expenses come first and the revenue after them, each side's lines in the order of its summary, categories and items standing alone among them | `CategoriesScreen`, `Categories.ofSide` | `categories_test.dart`: redix-api #193 R19: the expenses come first; an item standing alone is a row of its side |
| redix-api #193 R19: a new category is of the side chosen; one with no item is deleted by a swipe, and one with items stays and says why | `AddCategoryDialog`, `Categories.deleteCategory`, `SwipeToRemove` | `categories_test.dart`: a new category is of the side chosen; a category with no item is deleted |
| redix-api #193 R18, R19: an item is added standing alone, on the side chosen, or in a category, of its side | `AddItemDialog` | `categories_test.dart`: an item is added standing alone; an item added in a category is of its side |
| redix-api #193 R19: an item moves into another category of its side, or stands alone | `ItemCategoryDialog`, `Categories.moveItemTo` | `categories_test.dart`: an item moves into another category |
| redix-api #193 R11, G11: a new item starts with the sets its type starts from, unless others are chosen; its sets change from its menu, which names them and opens their columns | `ItemSetsChoice`, `ItemSetsDialog`, `ColumnSets.firstFor` | `categories_test.dart`: redix-api #193 G11, R11; an item points at other sets; an item with no contracts; an item's menu names |
| AC-41.3: an item takes columns of its own, a copy of its set under its name | `Categories.giveOwnColumns` | `categories_test.dart`: AC-41.3 |
| AC-39.1: dragging a line sends the order, and it stays where it was dropped | `Categories.moveLine`, `ApiList.reorder`, `SliverReorderableList` | `categories_test.dart`: AC-39.1 |
| Dragging an item orders its category | `Categories.moveItem` | `categories_test.dart`: dragging an item |
| A refused or lost order goes back to what the API holds | `ApiList.reorder` | `categories_test.dart`: a refused order; an order lost |
| AC-05.3: an item has no delete, only Disable and Enable | `ItemRow` | `categories_test.dart`: AC-05.3 |
| A category is disabled and enabled, and says so | `CategoryCard` | `categories_test.dart`: a category is disabled |
| A new item takes the type chosen | `AddItemDialog` | `categories_test.dart`: a new item is sent |
| A refused name stays in its dialog, with why | `ChangeDialog` | `categories_test.dart`: a refused name |
| redix-api #107 R2: a category's, an item's or a subgroup's name the naming rule refuses is refused before anything is sent, with the API's word | `Categories`, `ItemTables`, `isNamed` | `categories_test.dart`: redix-api #107 R2 |
| AC-46.8: an item lists every table its sheet prints, and only a subgroup is renamed or removed | `ItemTablesScreen` | `categories_test.dart`: AC-46.8: an item lists every table |
| A subgroup is added to the tables and renamed there | `ItemTablesScreen`, `ItemTables.addSubgroup` | `categories_test.dart`: a subgroup is added to the tables |
| A sub-table holds purchases: only an item that takes purchases offers one to add (the owner, 7 Nov 2026) | `ItemType.takesPurchases`, `ItemTablesScreen` | `categories_test.dart`: an item that takes no purchases offers no sub-table |
| A sub-table added here is offered in إضافة قيد as its table and sheet, الجلاي (دفعات العظم), and takes a purchase | `ItemTablesScreen`, `EntryTable.label` | `categories_test.dart`: a sub-table added here is offered in إضافة قيد |
| AC-46.8: dragging a table sends the order of every table and stays; a refused order goes back and says why | `ItemTables.move`, `ApiList.reorder` | `categories_test.dart`: AC-46.8: dragging a table; a refused order of tables |
| A named subgroup is removed by a swipe once confirmed in its row (redix-api #119); the general table and a contract do not swipe; one that entries use comes back and the refusal says why (redix-api #102) | `ItemTables.deleteSubgroup`, `SwipeToRemove` | `categories_test.dart`: a named subgroup is removed by a swipe; AC-46.8; a subgroup that entries use |
| An item's type changes from its menu, starting from the one it has; one with entries keeps it and the dialog says why | `ChangeItemTypeDialog`, `ItemTypeChoice`, `Categories.changeItemType` | `categories_test.dart`: an item's type changes from its menu; an item with entries keeps its type |
| A finished project shows its structure with nothing to change (AC-04.1) | `Project.mayChangeStructure` | `categories_test.dart`: a finished project |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |

The real app and API run it together on a real phone in `patrol_test/structure/categories_test.dart`, `items_test.dart` and `item_tables_test.dart`, which take the guide's pictures.

## Left to later use cases

| What | Use case |
| --- | --- |
| AC-05.1 on the phone: an item added is offered at entry; which tables an entry may take is the API's offer (redix-api UC-022, UC-027) | `TablePicker` | `add_entry_test.dart`: AC-05.1 |

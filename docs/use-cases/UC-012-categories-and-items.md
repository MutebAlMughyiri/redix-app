[Documentation](../README.md) › UC-012

# UC-012: Manage categories and items

**What it is for:** shaping what a project's entries are recorded against: its main categories, its items and each item's tables (FR-05, FR-38, FR-39). An item is a sheet: of expenses or of revenue, standing alone or in a main category of its side, and holding tables, each with its name and the project's columns it ticks (redix-api #193 R18 to R25, #196 R3). «رأس المال» is one such item, of revenue, with a table for each partner (R33). The web sets them up; the app shows them, read only (redix-app #126).
**Who uses it:** whoever holds `manageStructure` in the project, which is Finance. The way in follows that permission, and the app names no role.
**Issue:** redix-app #31 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; redix-app #126 "Setup only on the web: the app shows main categories, items and columns read only, and keeps export and import". The API side is redix-api #30.

## Screens

The project's settings on its home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Main categories, Items | `HomeScreen.categoriesKey(id)`, `itemsKey(id)` | Open the screens below; shown with `manageStructure` (redix-api #196 R1) |

[Main categories](../guide/categories.md), `CategoriesScreen` at `/projects/:projectId/categories`:

| Element | `Key` | Does |
| --- | --- | --- |
| A side's title | `CategoriesScreen.sideTitleKey(isRevenue: …)` | Expenses, then revenue: each its lines in the order its summary lists them |
| A side with none | `CategoriesScreen.emptySideKey(isRevenue: …)` | |
| A main category | `CategoriesScreen.cardKey(id)`, `categoryTileKey(id)`, `categoryNameKey(id)` | Its name; none shows its items (redix-api #196 R4) |
| How many items, or Disabled | `CategoriesScreen.categoryDetailsKey(id)` | |
| An item standing alone | `CategoriesScreen.itemKey(id)` | A line of its side |

[Items](../guide/categories.md#items), `ItemsScreen` at `/projects/:projectId/items`:

| Element | `Key` | Does |
| --- | --- | --- |
| A side's title | `ItemsScreen.sideTitleKey(isRevenue: …)`, `emptySideKey(isRevenue: …)` | |
| A main category's name | `ItemsScreen.groupNameKey(id)`, `noItemsKey(id)` | Its items under it, in the report's order; those standing alone last, under `groupNameKey('alone.{isRevenue}')` |
| An item | `ItemsScreen.itemKey(id)`, `CategoriesScreen.itemNameKey(id)`, `itemDetailsKey(id)` | Its name and how many tables it has, or Disabled |
| A table's chip | `ItemsScreen.chipKey(id)` | Its name; a contract's is its table's, its item's when left empty (redix-api #197 R4) |

Neither screen has a bottom button, a handle, a menu or a swipe, and a tap opens nothing. A list not read, and Try again, are `ApiListBody`'s.

## API calls

`Categories`, an `ApiList`, reads `GET /projects/{projectId}/categories` of redix-api's [UC-012](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/use-cases/UC-012-categories-and-items.md); the entry use cases call `GET .../categories/offered`. The app sends no change of them.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| The way in follows `manageStructure` | `ProjectSettingsCard`, `Permission.manageStructure` | `categories_test.dart`: without the permission there is no way in |
| redix-api #196 R4: main categories show in order with how many items each holds, and no item of theirs | `CategoryCard` | `categories_test.dart`: redix-api #196 R4 |
| redix-api #193 R19: the expenses come first and the revenue after them, each side's lines in the order of its summary; an item standing alone is a row of its side | `CategoriesScreen`, `Categories.ofSide` | `categories_test.dart`: redix-api #193 R19, twice |
| redix-api #196 R5: Items shows each side's items under their main category in the report's order, those standing alone last, each with a chip per table, a contract's by its name, and how many it has | `ItemsScreen`, `ItemRow` | `items_test.dart`: redix-api #196 R5, twice; a main category with no item |
| redix-app #126 R1, R2: the app changes no main category, item or table, for whoever shapes the structure too: no bottom button, handle, menu or swipe, a tap opens nothing, and nothing is sent | `CategoriesScreen`, `CategoryCard`, `ItemsScreen`, `ItemRow` | `categories_test.dart`, `items_test.dart`: redix-app #126 R1, R2 |
| AC-05.3: a disabled item is not offered in Add entry | `EntryTables` | `patrol_test/structure/items_test.dart`: AC-05.3 |
| AC-N03: nothing off a screen 360 points wide, in both languages | Each screen | `settings/account_test.dart`: AC-N03 |
| Adding, renaming, dragging, disabling, enabling and deleting a main category; adding an item, its side, main category, table percentages and order; an item's tables, their order, their dialog, a contract among them, and a finished project's gray buttons (AC-39.1, FR-38, AC-46.8, AC-46.9, AC-04.1, redix-api #102, #107 R2, #119, #193 R19 to R32, D29, D30, G16, G25, #196 R1, R3, R7, R8, G1, G10 to G12): **retired** 6 Dec 2026 on the phone (redix-app #126 D1); the web does them, redix-web-automation's `StructureTest` | | |
| A category opening to its items, Add item in a category, the tables asked in Add item and a table's own columns (redix-api #193 R22, R23, AC-41.3): **retired** 6 Dec 2026 (redix-api #196 R1, R4), read the rows above | | |

The real app and API run it together on a real phone in `patrol_test/structure/categories_test.dart` and `items_test.dart`, which take the guide's pictures.

## Left to later use cases

| What | Use case |
| --- | --- |
| AC-05.1 on the phone: an item added is offered at entry; which tables an entry may take is the API's offer (redix-api UC-022, UC-027) | `TablePicker` | `add_entry_test.dart`: AC-05.1 |

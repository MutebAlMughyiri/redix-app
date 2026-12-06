[Documentation](../README.md) › UC-012

# UC-012: Manage categories and items

**What it is for:** shaping what a project's entries are recorded against: its main categories, its items and each item's tables (FR-05, FR-38, FR-39). An item is a sheet: of expenses or of revenue, standing alone or in a main category of its side, and holding tables, each with its name and the project's columns it ticks (redix-api #193 R18 to R25, #196 R3). «رأس المال» is one such item, of revenue, with a table for each partner (R33). REDIX's web site sets them up and shows them; the app has no screen of them since 7 Dec 2026, the owner: «remove التصنيفات الرئيسية البنود الاعمده from app», and offers the active items' tables at entry.
**Who uses it:** whoever records entries: the app has no screen for it (the owner, 7 Dec 2026).
**Issue:** redix-app #31 and redix-api #196 "Setup made simple: main categories, items and columns each a page, a table picks its columns in a popup", after #193; redix-app #126 "Setup only on the web: the app shows main categories, items and columns read only, and keeps export and import". The API side is redix-api #30.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| AC-05.3: a disabled item is not offered in Add entry | `EntryTables` | `patrol_test/entries/add_purchase_test.dart`: AC-05.3 |
| Main categories and Items, read only, and the way in on the home with `manageStructure` (redix-api #193 R19, #196 R1, R4, R5, redix-app #126 R1, R2, AC-N03): **retired** 7 Dec 2026, the screens removed from the app (the owner: «remove التصنيفات الرئيسية البنود الاعمده from app»); the web shows them, redix-web-automation's `StructureTest` | | |
| Adding, renaming, dragging, disabling, enabling and deleting a main category; adding an item, its side, main category, table percentages and order; an item's tables, their order, their dialog, a contract among them, and a finished project's gray buttons (AC-39.1, FR-38, AC-46.8, AC-46.9, AC-04.1, redix-api #102, #107 R2, #119, #193 R19 to R32, D29, D30, G16, G25, #196 R1, R3, R7, R8, G1, G10 to G12): **retired** 6 Dec 2026 on the phone (redix-app #126 D1); the web does them, redix-web-automation's `StructureTest` | | |
| A category opening to its items, Add item in a category, the tables asked in Add item and a table's own columns (redix-api #193 R22, R23, AC-41.3): **retired** 6 Dec 2026 (redix-api #196 R1, R4), read the rows above | | |

The real app and API run AC-05.3 together on a real phone in `patrol_test/entries/add_purchase_test.dart`.

## Left to later use cases

| What | Use case |
| --- | --- |
| AC-05.1 on the phone: an item added is offered at entry; which tables an entry may take is the API's offer (redix-api UC-022, UC-027) | `TablePicker` | `add_entry_test.dart`: AC-05.1 |

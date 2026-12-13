[Documentation](../README.md) › [Use cases](../README.md) › UC-049, UC-050, UC-051, UC-063

# UC-049, UC-050, UC-051, UC-063: The summary and the reports

**Purpose:** the project's figures on its home, an item's report, the contracts, and completion and cost.

**Who uses it:** everyone in the project. Only whoever decides entries sees the way to what waits; only the manager sets the completion.

The home reads the figures again whenever it comes back into view, so an approval shows as soon as Finance returns (AC-34.1). The contracts report is the contracts screen (UC-020), reached from the home, which holds its PDF and Excel for whoever holds «يُصدر التقارير» (redix-api #131); the item reports, the actual balances and the VAT refund open from the home's buttons too, and Reports holds the periodic reports alone (the owner, 9 Nov 2026).

| Rule | Code | Test |
| --- | --- | --- |
| AC-34.1: the home shows the surplus, revenue, expenses and the difference | `SummaryCard` | `AC-34.1: the home shows the surplus, revenue, expenses and the difference`, `before any reconciliation there is no difference to show` |
| What waits opens the inbox, and coming back after approving there reads the figures again, as any change the API accepted while away does (redix-app #122 R8) | `HomeScreen._open`, `Session.changedWhile` | `what waits opens the inbox, and coming back reads the figures again` |
| Findings row 147: the card counts everything waiting, and says waiting expenses and waiting revenue apart, each only when something waits | `WaitingFigures`, `SummaryCard` | `summary_test.dart`: what waits opens the inbox |
| Field sees the figures and no way to approve | `SummaryCard._figures` | `Field sees the figures and no way to approve` |
| The home's revenue and expenses totals open to their categories with their totals, and a category opens nothing; المصروفات and الإيرادات, two buttons in Project settings, hold the items, each its own side with no switch (the owner, 9 and 12 Nov 2026) | `SummaryCard`, `ItemReportsScreen` | `the categories show only once a tile is tapped`; `a category on the home opens nothing`; `المصروفات and الإيرادات are two screens` |
| A category opens to its items with their totals, an item to its report | `ItemReportsScreen` | `a category opens to its items with their totals, and an item opens its report` |
| redix-api findings row 328 (the owner, 24 Nov 2026): a category names under it how many items it shows and how many approved entries they hold, an item how many of its tables hold one and how many entries it holds, as the API's summary counts them and the item's report shows them | `ItemTotal.entryCount`, `ItemTotal.tableCount`, `CategoryTotal.entryCount`, `ItemReportsScreen` | `summary_test.dart`: redix-api findings row 328 |
| BR-06, redix-api #109: the revenue side is its categories and its sheets in none, in the structure's order, adding up to the revenue | `SummaryFigures.revenueCategories` | `BR-06, redix-api #109: the revenue side is its categories` |
| UC-063: everyone sees the completion the API computed, and no cost line beside it; nobody types it (7 Nov 2026) | `SummaryCard` | `UC-063: everyone sees the completion the API computed, and no cost line beside it` |
| AC-30.1, redix-api #193 R32: an item report shows its total and each of its tables, a contract's with its value, what was paid and what remains; each row what it shows under its table's own columns, a list by its choice, an amount as money, and no bill number (redix-api #129, R1) | `ItemReportScreen._table`, `ReportColumn` | `AC-30.1, redix-api #193 R32: an item report shows its total and each of its tables` |
| UC-050 (the owner, 8 Dec 2026): a sheet of one table of entries is that table: its rows show under the item's total, with no card repeating its name and total; its title names its category only when the category holds other sheets too, the project otherwise, as the API's report says (`categoryHoldsOthers`); a contract keeps its card | `ItemReportFigures.holdsOneTable`, `ItemReportFigures.categoryHoldsOthers`, `ItemReportScreen` | `UC-050, the owner 8 Dec 2026: a sheet of one table shows its entries at once, and its category is named only beside other sheets` |
| redix-api #193 R37, D34: a sheet that calculates its tables' shares says each one's with two decimals; another says none | `ItemReportFigures.showsTablePercentages`, `formatShare` | `redix-api #193 R37, D34`; `redix-api #193 R37` |
| AC-31.1: Contracts shows each contract with its value, what is paid and what remains, an overrun with an alert; Reports holds the periodic reports alone (the owner, 9 Nov 2026) | `ContractsScreen` | `contracts_test.dart`: FR-07, AC-31.1; AC-07.1, AC-31.1 |

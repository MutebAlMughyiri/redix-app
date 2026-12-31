[Documentation](../README.md) › [Use cases](../README.md) › UC-047, UC-048, UC-056

# UC-047, UC-056: Revenue and the VAT refund page

**Purpose:** show the approved expenses of any period for the VAT refund, and take them as the accountant's workbook and their files as one ZIP. Revenue is entered from Add entry and listed in القيود (UC-033).

**No Revenue screen and no sales invoice** (the owner, 8 Nov 2026: "remove those completely"). Revenue is entered from Add entry, on a revenue item's table, waits for approval, and shows in القيود with every other entry, where an approved one is removed by whoever holds the removal (redix-api #119). The sales invoice, its route and its table went; RedixReal held none.

**Who uses it:** whoever holds `seeRevenue` sees revenue; whoever holds `recordRevenue` records it. Whoever holds `seeVat` and sees every table opens the VAT refund page; whoever also holds `downloadVatStatement` takes its workbook and its ZIP, gray for anyone else (redix-api #106 R12, #131, #208 R3).

## The VAT refund page

«استرجاع الضريبة» on the project's settings card opens `VatStatementScreen` (the owner, 28 Dec 2026, redix-app #113), as the web's VAT refund page does. It is read only. The app shows and stores no VAT (redix-api #96, D4): the workbook works it out as a formula on each total (D19).

| Part | Key | What it does |
| --- | --- | --- |
| A row of years, from the project's start to this year | `YearChips.yearKey(year)` | Chooses whose quarters the buttons fill; the period stays as it is |
| Quarters 1 to 4 | `QuarterPicker.quarterKey(1..4)` | Fills the days with the quarter's first and last day, chosen while it is the period |
| From and to | `VatStatementScreen.fromKey`, `toKey` | Pick a day; a first day after the last moves the last to it, and one more than two years before it moves the last to two years less a day after it, where the last day's picker ends (the owner, 31 Dec 2026, redix-api #225 row 689) |
| The workbook | `ReportFileButtons.buttonKey('vat-<from>-<to>', ReportFileKind.excel)` | Saves or shares the period's workbook |
| The files | `ReportFileButtons.buttonKey('vat-<from>-<to>', ReportFileKind.vatFiles)` | Saves or shares every file of the listed expenses as one ZIP |
| Each expense | `VatStatementScreen.rowKey(number)` | Its description, then its entry number, date, company and VAT number, and its total |
| Under the list | `countKey`, `totalKey`, `withoutFilesKey` | How many expenses, their total, how many have no file, as the API reckons them |
| An empty period | `emptyKey` | Says it holds no approved expense |
| Not every table seen | `refusalKey` | Says it needs every table, and nothing is read |

API calls: `GET /projects/{id}/vat-statement?from&to` for the list, `GET .../vat-statement/xlsx?from&to` for the workbook, and `GET .../vat-statement/zip?from&to` for the ZIP, through `VatStatement` and `ReportFiles`.

| Rule | Code | Test |
| --- | --- | --- |
| redix-app #113: the page opens on this quarter and lists its approved purchases and contract payments, oldest first, with how many they are, their total and how many have no file | `VatStatementScreen`, `VatStatement.readPeriod`, `quarterOf` | `the page opens on this quarter and lists its approved expenses, with how many they are, their total and how many have no file` |
| redix-app #113: an empty period grays both downloads, saying it holds no approved expense | `VatStatementScreen._statementOf` | `an empty period lists nothing and grays both downloads, saying it holds no approved expense` |
| AC-32.2: a quarter button fills the period with its first and last day, and the workbook is that period's | `QuarterPicker`, `quarterOf`, `VatStatementScreen.fileNameOf` | `AC-32.2: a quarter button fills the period with its first and its last day, and the workbook is of that period` |
| redix-app #113: a year chosen only changes whose quarters the buttons fill | `QuarterPicker`, `YearChips` | `a year chosen only changes whose quarters the buttons fill: the period and its statement stay as they were` |
| AC-32.2: a period never ends before it starts | `VatStatementScreen.periodOf` | `AC-32.2: a period never ends before it starts: a first day after the last moves the last day to it` |
| The owner, 31 Dec 2026, redix-api #225 row 689: a period runs two years at most, two years less a day from its first day, as the API refuses a longer one | `VatStatementScreen.lastDayFrom`, `VatStatementScreen.periodOf` | `the owner, 31 Dec 2026, redix-api #225 row 689: a period runs two years at most: a first day more than two years before the last moves the last day to two years less a day after it`; Patrol `a period of two years less a day is kept as picked, the last day picker ending there` |
| redix-app #113: the files of the period are taken as one ZIP | `ReportFileKind.vatFiles`, `ReportFiles.hand` | `the files of the period shown are taken as one ZIP` |
| redix-app #113: while a file is missing the ZIP is gray naming its entry, as the ZIP itself refuses, and the workbook is still taken | `VatStatementFigures.entryMissingAFile`, `VatStatementScreen._statementOf` | `while a file is missing the ZIP is gray naming its entry, as the ZIP refuses, and the workbook is still taken` |
| redix-api #131, #208 R3: without `downloadVatStatement` both downloads show gray, never hidden | `Project.wholeLacking`, `ReportFileButtons` | `without downloadVatStatement the list shows and both downloads show gray, never hidden` |
| redix-api #106 R12: whoever does not see every table is told why, and the statement is not read | `VatStatementScreen._read`, `Project.wholeLacking` | `whoever does not see every table is told why, and the statement is not read` |
| redix-app #113: without `seeVat` the page's button shows gray, saying why | `ProjectSettingsCard._button`, `screenNeeds` | `without seeVat the VAT refund page's button shows gray, saying why, never hidden` |

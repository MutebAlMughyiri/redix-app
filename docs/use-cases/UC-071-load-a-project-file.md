[Documentation](../README.md) › UC-071

# UC-071: Export a project's tables, and import a file

**What it is for:** moving a project's tables to another project, and bringing in a project that lived in Excel (FR-57, BR-43, redix-api #193 R13, #199). Export hands over the project's tables as a project workbook, the template to fill; Import reads it, or a JSON project file. Import adds to a project what the file has and it lacks, and changes or removes nothing (R16); the entries a file carries are recorded and approved through the same rules as Add entry, its actual balances entered and its report issued. One refusal, and nothing is saved.
**Who uses it:** whoever holds `exportProjectFile` exports, and `importProjectFile` imports into a project not finished (redix-api #208 R3).
**Issue:** redix-api #132 "Load a project's JSON file into REDIX: its structure, entries, actual balances and last report", and #193 "Templates and columns: their logic reviewed against what the owner needs, then refactored"; the API side is redix-api's UC-071.

## Screens

More info, under Close project (the owner, 8 Dec 2026; [guide](../guide/project-file.md)):

| Element | `Key` | Does |
| --- | --- | --- |
| تصدير الجداول | `ProjectInfoScreen.exportTablesKey` | Hands over the project's tables as a workbook (`.xlsx`), saved or shared, as a report's file is; gray, saying why, without `exportProjectFile` |
| استيراد ملف | `ProjectInfoScreen.importFileKey` | Opens the phone's files for a `.json` or a workbook (`.xlsx`); gray, saying why, without `importProjectFile` or in a finished project |
| The question | `ConfirmDialog.titleKey`, `explanationKey`, `confirmKey`, `cancelKey` | Names the file, and what it would add, as the API's preview says; or that the project has everything in it already |
| What was imported | `importedKey` | The bar: what it added, and for a file that carries entries how many in how many tables, and the report, all from the API's own answer |
| Another refusal | `messageKeyOf('projects.loadFile.<code>')` | The bar: not a project file, a newer one, a project holding entries, what loading entries needs |

`ProjectFileRefusalsScreen` at `/projects/:projectId/project-file/refused`, opened when parts are refused:

| Element | `Key` | Does |
| --- | --- | --- |
| Nothing was saved | `ProjectFileRefusalsScreen.headingKey` | The line over the list, in the refusal color |
| A refusal | `ProjectFileRefusalsScreen.refusalKey(index)` | Its title is where it is, the file's item, table and «#» with the row's place, or a set's or a list's name; its subtitle why, in its owner's own word (D14) |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{projectId}/project-file/xlsx` | Export (redix-api #199 R6) |
| `POST /projects/{projectId}/project-file?preview=true` | Import, before its question: nothing is saved |
| `POST /projects/{projectId}/project-file` | Import, once confirmed: the file, sent as every file is, so it waits the file timeout (UC-070) |
| `GET /projects` | After the answer |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| AC-57.2, redix-api #193 D10, #208 R1: without their permissions both buttons stand gray, whatever else one holds; with them both work, without `editProject` | `Project.lacking`, `Project.refusal`, `ProjectInfoScreen._fileButton` | `project_file_loading_test.dart`: AC-57.2, twice; Patrol `project_file_test.dart`: AC-57.2 |
| redix-api #193 R13: a project that holds entries imports too, and a finished one is gray | `Project.refusal` | `project_file_loading_test.dart`: redix-api #193 R13; `buttons_test.dart` |
| Retired: the button gray once the project holds an entry (AC-57.3, D4, D15), and without what loading entries needs (findings rows 342 and 428); the API refuses those files itself, and the bar says why | - | - |
| FR-57, redix-api #193 R13, R16: the question names the file and what it adds, and going back imports nothing; a file whose parts are all there says so | `importProjectFile`, `Projects.previewImport`, `ProjectFileImport.lineIn` | `project_file_loading_test.dart`: FR-57, redix-api #193 G7; a file whose tables the project has already |
| FR-57, AC-57.1: once imported the bar says what the API brought in, and the button stays | `importProjectFile`, `Projects.importFile` | `project_file_loading_test.dart`: FR-57, AC-57.1; Patrol `project_file_test.dart`: AC-57.1 |
| AC-57.5, D14: every refusal is listed by where it is, each in its owner's word, and nothing changes | `ProjectFileRefusalsScreen`, `ProjectFileRefusal`, `ProjectFileOwner` | `project_file_loading_test.dart`: AC-57.5, D14; Patrol `project_file_test.dart`: AC-57.5 |
| D9: a file that carries entries and no report is imported with a bar that names no report | `ProjectFileImport.lineIn` | `project_file_loading_test.dart`: D9 |
| AC-29.3: a report the project issued already is listed with its number | `ProjectFileRefusal.reasonIn` | `project_file_loading_test.dart`: AC-29.3 |
| redix-api #199 R6: the workbook تصدير الجداول hands is read back by استيراد ملف, which says it adds nothing | `ReportFileKind.tables`, `InvoiceCapture.fromProjectFiles` | Patrol `project_file_test.dart`: redix-api #199 R6 |
| AC-57.9: a file that is not a project file says so in the bar | `importProjectFile` | `project_file_loading_test.dart`: AC-57.9; Patrol `project_file_test.dart`: AC-57.9 |
| Picking nothing asks nothing and sends nothing | `importProjectFile`, `InvoiceCapture.fromProjectFiles` | `project_file_loading_test.dart`: a person who picks nothing |

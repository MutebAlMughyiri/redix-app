[Documentation](../README.md) › UC-074

# UC-074: Templates, each manager's own

**What it is for:** starting a project from tables already shaped. Whoever is signed in keeps templates of their own: made from the default or saved from a project, shaped on the structure's own screens, and chosen when a new project is registered; nobody else sees them.
**Who uses it:** anyone signed in; saving a project as a template needs `manageStructure` in it; the default is everyone's to open and the admin's alone to shape.
**Issue:** redix-api #111 "Private templates per project manager"; the API side is redix-api's UC-074.

## Screens

**Templates** (`TemplatesScreen`, `/templates`), from Shared settings:

| Element | `Key` | Does |
| --- | --- | --- |
| Templates, in Shared settings | `SharedSettingsScreen.templatesKey` | Opens the screen |
| New template | `TemplatesScreen.addKey` | Asks a name, and makes a template from the default |
| A template's name | `TemplatesScreen.nameKey(id)` | The default says «القالب الافتراضي، للجميع»; every other its own name |
| Its counts | `TemplatesScreen.countsKey(id)` | How many categories and items it holds (`templates.counts`) |
| Its row | `TemplatesScreen.rowKey(id)` | A tap opens it on Categories, as a project the user reads and, where they may, shapes (`Template.asProject`, D2) |
| Its menu | `TemplatesScreen.menuKey(id)`, `TemplatesScreen.renameKey` | The user's own only: Rename |
| Its swipe | `TemplatesScreen.rowKey(id).swipe`, `.question` | The user's own only: asks «حذف القالب «…»؟ تبقى بنية المشاريع التي أُنشئت منه كما هي.» in the row, then deletes it; refused while a project waiting for approval starts from it (`templates.templateInUse`) |

**Save as template**, in More info's name menu, for whoever holds `manageStructure`, a finished project included, since saving changes nothing in it:

| Element | `Key` | Does |
| --- | --- | --- |
| Save as template | `ProjectInfoScreen.saveAsTemplateKey` | Asks the template's name, the project's at first |
| What a template keeps | `ProjectInfoScreen.saveAsTemplateHintKey` | «تُحفظ التصنيفات والبنود وجداولها وأعمدتها، دون القيود وطرق الدفع والموردين.» |

**New project**: Copy categories and items from (`NewProjectScreen.structureSourceKey`) offers the default, then the user's own templates, each marked «قوالبي»; never an earlier project.

**A column's swipe** on an item's Columns asks how many entries lose its value (`columns.removeQuestion`), read from `GET .../columns/{id}/values-count`; a template's column asks plainly.

## API calls

| Call | When |
| --- | --- |
| `GET /templates` | Templates and New project open |
| `POST /templates`, `PUT /templates/{id}`, `DELETE /templates/{id}` | New template, Rename, the swipe |
| `POST /projects/{id}/save-as-template` | Save as template |
| `GET /projects/{projectId}/items/{itemId}/columns/{columnId}/values-count` | A column's swipe |

## Rules

| Rule | Where | Proven by |
| --- | --- | --- |
| The default first, then the user's own with their counts; only the user's own renames and swipes (R2, R8) | `TemplatesScreen`, `TemplateRow` | `templates_test.dart`: R2, R8 |
| A new template is made by its name, a name the rule refuses refused before it is sent (R5) | `Templates.add` | `templates_test.dart`: R5 |
| Rename, a name taken refused in the API's word (R5, G6) | `Templates.rename` | `templates_test.dart`: R5, G6 |
| The swipe asks in the template's words; refused while a waiting project starts from it (R5, D5) | `SwipeToRemove.question`, `Templates.delete` | `templates_test.dart`: R5, D5 |
| A tap opens it on the structure's screens (D2) | `Template.asProject`, `Project.template` | `templates_test.dart`: D2 |
| Save as template, with what a template keeps, for whoever holds `manageStructure` (Q2, R10) | `ProjectInfoScreen` | `templates_test.dart`: Q2, R10; `permission_gates_test.dart` |
| New project copies from the default or the user's templates, never a project (D1, AC-05.2) | `NewProjectScreen` | `categories_test.dart`: redix-api #111 D1, AC-05.2 |
| A column's swipe names how many entries lose its value (R6) | `Columns.valuesCount`, `ItemColumnsScreen` | `item_columns_test.dart`: redix-api #111 R6 |

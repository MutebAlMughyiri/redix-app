[Documentation](../README.md) › UC-006

# UC-006: Manage projects and units

**What it is for:** creating a project with its units and description, keeping its own record on one page, More info, where units are added and the project is renamed, described and closed (FR-04, redix-api #93).
**Who uses it:** whoever registers a project becomes its manager (UC-066); `editProject` renames it and keeps its time zone, location and description, `addUnits`, `editUnits` and `deleteUnits` add, rename and delete units, and `closeProject` closes it, which Finance holds (redix-api #208 R3); each control is drawn for everyone, gray with its reason without its permission (R1); everyone with a role in it reads More info (UC-009).
**Issue:** redix-app #26 and redix-api #93; the API side is redix-api #24.

## Screens

[Settings](../guide/settings.md), `SharedSettingsScreen` at `/settings`, opened from the settings button on the list's top bar (`ProjectsScreen.sharedSettingsKey`) or a project's home (`HomeScreen.sharedSettingsKey`):

| Element | `Key` | Does |
| --- | --- | --- |
| What Settings shows | `SharedSettingsScreen.bodyKey` | Every part below, scrolled up and down |
| Who is signed in | `SharedSettingsScreen.whoKey` | Their name over their email |
| Switch project | `SharedSettingsScreen.switchProjectKey` | Goes to the list (UC-010) |
| Default project | `SharedSettingsScreen.defaultProjectKey` | Chooses the project sign-in opens |

More info opens from a project's home (`HomeScreen.projectInfoKey`), for everyone in it (the owner, 9 Nov 2026).

[More info](../guide/projects.md#more-info), `ProjectInfoScreen` at `/projects/:projectId/info`, reading the project live from the app's list:

| Element | `Key` | Does |
| --- | --- | --- |
| What More info shows | `ProjectInfoScreen.bodyKey` | Every part below, scrolled up and down |
| Name | `ProjectInfoScreen.nameKey` | The project's name |
| UUID | `ProjectInfoScreen.projectIdKey` | The project's UUID, which someone types to ask to join it (UC-075, redix-api #202 R4) |
| Copy UUID | `ProjectInfoScreen.copyIdKey` | For everyone in the project: copies the UUID and says so (D5) |
| Rename | `ProjectInfoScreen.renameKey` | Active projects, with `editProject`: asks for the name, starting from the current one (BR-38) |
| Details | `ProjectInfoScreen.detailsKey` | The start date, and Read-only once finished |
| Status | `ProjectInfoScreen.statusKey` | Active or Finished |
| Units | `ProjectInfoScreen.unitsKey` | The heading of the units |
| Add unit | `ProjectInfoScreen.addUnitKey` | Active projects, with `addUnits`: asks for a name and adds the unit at the end |
| Unit name, in the Add unit dialog | `OneFieldDialog.fieldKey` | |
| Add unit, in the dialog | `ChangeDialog.saveKey` | Sends the unit; disabled while waiting |
| Message, in the dialog | `ChangeDialog.messageKey` | One line saying why the unit was refused |
| A unit | `ProjectInfoScreen.unitKey(id)` | The project's units, in order |
| No units yet | `ProjectInfoScreen.noUnitsKey` | Shown while the project has no units |
| A unit's menu | `ProjectInfoScreen.unitMenuKey(id)` | Always there; the shared unit is not on the list |
| Rename unit, in the menu | `ProjectInfoScreen.renameUnitKey` | Active projects, with `editUnits`: asks for the name, starting from the current one |
| Delete, in the menu | `ProjectInfoScreen.unitRowKey(id).delete` | Active projects, with `deleteUnits`: asks, then deletes it (redix-api #208 R6) |
| A unit's swipe | `ProjectInfoScreen.unitRowKey(id).swipe` | Active projects, with `deleteUnits`: swiped from its end toward its start, it is deleted once confirmed in its row (redix-api #119); one in use comes back and the refusal says why (redix-api #102) |
| The red bar | `ProjectInfoScreen.unitRowKey(id).bar` | Inside each unit's card, for whoever may delete it (redix-app #88) |
| The name, in the rename dialogs | `OneFieldDialog.fieldKey` | |
| Save, in the rename dialogs | `ChangeDialog.saveKey` | Sends the name; a refusal stays in the dialog (`ChangeDialog.messageKey`) |
| Time zone | `ProjectInfoScreen.timeZoneKey` | The zone the project's entries count their today in, with its UTC offset (redix-app #107) |
| The time zone's menu | `ProjectInfoScreen.timeZoneMenuKey` | Always there; its choice works in active projects, with `editProject` |
| Time zone, in the menu | `ProjectInfoScreen.changeTimeZoneKey` | Opens the sheet of the zones the API offers (`ProjectInfoScreen.timeZonesKey`), each `ProjectInfoScreen.timeZoneOptionKey(name)` |
| Location | `ProjectInfoScreen.locationKey` | Where the project's real estate is (redix-api #194) |
| Open in maps | `ProjectInfoScreen.openLocationKey` | Once a map link is kept: opens it in the phone's maps app or browser |
| No location yet | `ProjectInfoScreen.noLocationKey` | Shown while the project has no map link |
| The location's menu | `ProjectInfoScreen.locationMenuKey` | Always there; its choice works in active projects, with `editProject` |
| Location, in the menu | `ProjectInfoScreen.changeLocationKey` | Asks for the map link, starting from the kept one; empty removes it; a link that is not https is refused in the dialog (`ChangeDialog.messageKey`) |
| Description | `ProjectInfoScreen.descriptionHeadingKey` | The heading of the description |
| The description's field | `ProjectInfoScreen.descriptionKey` | For everyone, holding the kept description or "No description yet."; it takes typing in active projects, with `editProject`: up to 2,000 characters, counted, and reading the project again never replaces what is typed |
| Save description | `ProjectInfoScreen.saveDescriptionKey` | Sends it; says "Description saved." (`messageKeyOf('projectInfo.saved')`), or why it was refused, keeping what was typed |
| Close project | `ProjectInfoScreen.closeKey` | Active projects, with `closeProject`: asks first |
| The project's name, in the question | `ConfirmDialog.subjectKey` | Which project is being closed |
| What closing means, in the question | `ConfirmDialog.explanationKey` | It becomes read-only, and this cannot be undone |
| Close project, in the question | `ConfirmDialog.confirmKey` | Closes the project; the page turns read-only |
| Cancel, in the question | `ConfirmDialog.cancelKey` | Changes nothing |

[Home](../guide/home.md), `HomeScreen` at `/projects/:projectId`, and the elements of the list, `ProjectsScreen` at `/` (UC-010):

| Element | `Key` | Does |
| --- | --- | --- |
| New project | `ProjectsScreen.newProjectKey` | Opens the new project form |
| A project's card | `HomeScreen.cardKey(id)` | The project's buttons; its start date, status and units are on More info |
| Name | `HomeScreen.titleKey` | The project's name, in the top bar |
| Finished · Read-only | `HomeScreen.finishedKey(id)` | Only on a finished project, one line at the top of the card |
| No projects yet | `ApiListBody.emptyKey` | Shown while there are no projects |
| Could not load | `ApiListBody.messageKey` | Shown when the list cannot be read |
| Try again | `ApiListBody.retryKey` | Reads the list again |

New project, `NewProjectScreen` at `/projects/new`:

| Element | `Key` | Does |
| --- | --- | --- |
| Project name | `NewProjectScreen.nameKey` | Any name of 1 to 100 characters |
| Description (optional) | `NewProjectScreen.descriptionKey` | Up to 2,000 characters, counted; also on Register a project (UC-066) |
| Start date | `NewProjectScreen.startDateKey` | Today until changed; opens the date picker |
| Unit name | `NewProjectScreen.unitNameKey` | The next unit to add |
| Add unit | `NewProjectScreen.addUnitKey` | Adds it to the list below; disabled while the name is empty |
| A unit | `NewProjectScreen.unitKey(index)` | A unit to be created with the project |
| A unit's swipe | `NewProjectScreen.unitKey(number).swipe` | Takes it off the list; each unit keeps the number it was added with, so the next keeps its place (redix-api #102) |
| Create project | `NewProjectScreen.submitKey` | Sends everything at once; disabled while waiting |
| Message | `NewProjectScreen.messageKey` | One line saying why it was refused |

## API calls

| Call | When |
| --- | --- |
| `GET /projects` | Opening Projects, Try again, and after every answer to a change |
| `POST /projects` | Create project: the name, the start date, the units and the description, at once |
| `POST /projects/{projectId}/units` | Add unit |
| `PUT /projects/{projectId}` | Rename project |
| `PUT /projects/{projectId}/description` | Save description |
| `PUT /projects/{projectId}/time-zone` | A zone chosen in the sheet |
| `PUT /projects/{projectId}/location` | Save, in the location dialog |
| `PUT /projects/{projectId}/units/{unitId}` | Rename unit |
| `DELETE /projects/{projectId}/units/{unitId}` | Delete unit, once confirmed |
| `POST /projects/{projectId}/close` | Close project, once confirmed |

All go through `Session`, which renews an expired access token once and sends again. Nothing about projects is kept on the phone, so these screens need a network.

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| Everyone sees Switch project and the default project | `SharedSettingsScreen` | `shared_settings_test.dart`: anyone else sees Switch project and the default project |
| More info opens from a project's home, for everyone in it, and Settings holds no project screen | `ProjectSettingsCard` | `shared_settings_test.dart`: a project's More info, permissions, users, categories and items, and payment methods open from its home; `home_test.dart`: a reader or a field supervisor has More info |
| The home shows no start date, status or units; More info shows them, the units in order (redix-api #93 R1) | `ProjectSettingsCard`, `ProjectInfoScreen`, `UnitsSection` | `home_test.dart`: R1; `project_info_test.dart`: R1 |
| redix-api #107 R2, R8: what the API's project rules would refuse is refused before anything is sent, with the API's word: a new project as `refusalOfProject` mirrors `newProject` (the name, the description past `projectDescriptionMaxLength`, two units of one name; the last found, as the API keeps it); a rename, a unit's name or a new unit the naming rule refuses (`isNamed`); a description too long. Both description fields take their `maxLength` from the API's limit | `Projects`, `project_rules.dart`, `naming.dart`, `AppConfig.fieldLengthOf` | `project_rules_test.dart`; `new_project_test.dart`, `project_info_test.dart`: redix-api #107 R2 |
| A finished project's home says in one line that it is finished and read-only (R13) | `ProjectSettingsCard` | `home_test.dart`: R13; `project_info_test.dart`: closing makes it finished |
| Everyone in the project reads More info and its description; only its permissions change it, and only while it is open, every control gray otherwise (R8, AC-04.1, redix-api #208 R1) | `Project.refusal`, `ProjectInfoScreen` | `project_info_test.dart`: R8; a finished project shows read-only; whoever manages an open project has Rename, Add unit…; `permission_gates_test.dart`: More info's five gates |
| The description is kept, empty clears it, and saving says "Description saved." (R3, R12) | `Projects.describe`, `ProjectInfoScreen` | `project_info_test.dart`: R3, R12; the description kept starts the field |
| A description has at most 2,000 characters, counted, on More info and New project (R10) | `Limit.projectDescription`, from `GET /config` | `project_info_test.dart`: R10; `new_project_test.dart`: R10 |
| A refused or unsent description says why and keeps what was typed; reading the project again never replaces it (R14) | `ProjectInfoScreen` | `project_info_test.dart`: R14, three tests |
| A description can be written when the project is made, and none is needed (R5) | `Projects.create` | `new_project_test.dart`: R5, two tests |
| The admin reads the description before deciding; a project with none shows no line (R11) | `RegisteredProjectsScreen` | `registered_projects_test.dart`: R11, two tests |
| A new project is in Riyadh; whoever holds `editProject` puts it in another zone the API offers, and everyone else reads it (redix-app #107 R2, D3) | `Projects.setTimeZone`, `ProjectInfoScreen`, `TimeZoneLine` | Patrol `time_zone_test.dart`: R2; D3, two cases |
| Whoever holds `editProject` keeps one map link as the project's location, and More info offers to open it (redix-api #194 R2, R7) | `Projects.locate`, `ProjectInfoScreen`, `LocationLine` | Patrol `more_info_test.dart`: redix-api #194 R2, R7 |
| A location is empty, which removes it, or an https link with no space of at most `projectLocationMaxLength` characters; any other is refused in the dialog with the API's word, nothing sent (redix-api #194 R9) | `isMapLink`, `Limit.projectLocation` | Patrol `more_info_test.dart`: redix-api #194 R9 |
| Everyone in the project reads the location; only `editProject` changes it (redix-api #194 R6) | `ProjectInfoScreen`, `LocationLine` | Patrol `more_info_test.dart`: redix-api #194 R6 |
| A project is created with its units, at once | `Projects.create`; `ProjectsEndpoints.Create` in the API | `new_project_test.dart`: a project is created with its units; Patrol |
| A unit typed but not yet added goes with the project | `NewProjectScreen` | `new_project_test.dart`: a unit typed but not yet added |
| A project needs no units | `NewProjectScreen` | `new_project_test.dart`: a project needs no units |
| Add unit waits for a name | `NewProjectScreen` | `new_project_test.dart`: Add unit waits for a name |
| A refused name shows its own line, and nothing typed is lost | `ApiList.change`, `NewProjectScreen` | `new_project_test.dart`: a refused name; `project_info_test.dart`: a refused name stays in the dialog |
| Without a network the form and the close say so, and nothing changes | `ApiList.change` | `new_project_test.dart`: without a network; `project_info_test.dart`: closing without a network |
| A refusal with no code shows the general word | `ApiList.change` | `project_info_test.dart`: a refusal with no code |
| A read waits for the changes sent before it, so going back while a permission is being saved still shows it on the home | `Session.get`, `Session._remember` | `user_permissions_test.dart`: going back while a permission is being saved |
| An expired access token is renewed once for each read, one renewal after another, so reads at once keep the session open | `Session._send`, `Session.renew` | `projects_test.dart`: an expired access token |
| A unit is swiped off the list until the project is created (redix-api #102) | `NewProjectScreen` | `new_project_test.dart`: redix-api #102: a unit is swiped off the list until the project is created |
| The start date is today until changed, and shows as dd.MM.yyyy (NFR-04) | `NewProjectScreen`, `formatDate` | `new_project_test.dart`: the start date; `date_format_test.dart` |
| Closing asks first and says what it means; Cancel changes nothing | `ProjectInfoScreen`, `ConfirmDialog` | `project_info_test.dart`: closing asks first |
| A finished project is read-only and stays listed (AC-04.1) | `Project.isFinished`, `ProjectInfoScreen`; `Gate.Changes` in the API | `project_info_test.dart`: a finished project shows read-only; `home_test.dart`: R13; Patrol |
| The list says when it is empty, and when it cannot load | `ApiList.load`, `ApiListBody` | `projects_test.dart`: with no projects yet; without a network |
| Every list builds only the rows in view, each as it scrolls into view, with what a screen adds before or after them (redix-api #232 R12) | `ApiListBody`, `ListRows` | `ui/api_list_body_test.dart`: redix-api #232 R12 (both) |
| The list is read again after every answer, so someone else's change shows | `ApiList.change` | `project_info_test.dart`: a project someone else closed |
| A unit's name that repeats is refused with its own word, on the form and in Add unit (BR-37) | The API; the words `projects.unitNameTaken`, `register.unitNameTaken` | `new_project_test.dart`: a unit name the project already has; `project_info_test.dart`: BR-37, two tests |
| Whoever holds `editProject` renames the open project, and `editUnits` its units, each starting from the current name; More info and the home follow (BR-38) | `Projects.rename`, `Projects.renameUnit`, `OneFieldDialog` | `project_info_test.dart`: whoever edits the project renames it; a unit is renamed from its menu |
| A unit is deleted by a swipe once confirmed in its row (redix-api #119); a refused one comes back and the refusal says why (BR-38, redix-api #102) | `Projects.deleteUnit`, `SwipeToRemove` | `project_info_test.dart`: a unit is removed by a swipe; a refused unit comes back |
| A unit's ⋮ holds Rename and Delete gray without `editUnits` and `deleteUnits` or in a finished project, and it does not swipe away (redix-api #208 R6) | `UnitRow` | `project_info_test.dart`: `BR-38, redix-api #208 R6: without editing and deleting units …`; a finished project shows read-only |
| More info shows the project it was opened from | `Projects.latest` | `project_info_test.dart`: More info of a second project |
| A project with entries waiting for approval stays open, and the refusal says why (BR-35) | `showRefusalOf`, the word `projects.pendingEntries` | `project_info_test.dart`: BR-35; Patrol |
| Arabic names show as typed | `jsonOf` | `projects_test.dart`: Arabic names |
| AC-N03: right to left in Arabic, left to right in English, nothing off a screen 360 points wide | Each screen | `settings/account_test.dart`: AC-N03, once per language |

## Left to later use cases

| What | Use case |
| --- | --- |
| Refusing new entries and approvals in a finished project | Each entry use case |
| Settings' other rows | Their own use cases, from UC-007 |

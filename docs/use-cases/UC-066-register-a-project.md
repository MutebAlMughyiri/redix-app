[Documentation](../README.md) › UC-066

# UC-066: Register a project, and approve it

**What it is for:** registering a new project from the project list, and the admin's list of what is waiting.
**Who uses it:** anyone signed in registers, as the project's manager. Only the admin sees Registered projects.
**Issue:** redix-app #79; the API side is redix-api #83. The public form on the sign-in page went with redix-api #190 "Sign in by a code sent to the email, Google the second way: every account gets an email and a mobile first, then the password goes" (R15).

## Screens

| Screen | `Key` | Does |
| --- | --- | --- |
| Projects | `ProjectsScreen.newProjectKey` | Opens Register new project |
| Register new project | `NewProjectScreen.*Key` | The project; whoever is signed in is its manager |
| A waiting project | `ProjectsScreen.statusKey(id)` | Says it is waiting, with nothing to do |
| A rejected project | `ProjectsScreen.reasonKey(id)` | Says why |
| Settings | `SharedSettingsScreen.registeredKey` | With `approveProjects`: opens Registered projects |
| Registered projects, at `/registered-projects` | `RegisteredProjectsScreen.approveKey(id)`, `rejectKey(id)` | What is waiting, with the manager's details |

## Rules and where they are proven

| Rule | Test |
| --- | --- |
| Register new project is on the project list, for whoever is signed in; the sign-in screen has no way to it (redix-api #190 R15) | `new_project_test.dart`; `patrol_test/projects/new_project_test.dart` |
| A refusal stays on the form with what was typed | `new_project_test.dart`: a refused name |
| redix-api #107 R2: what the API would refuse is refused on the form before anything is sent, with its word and in its order (`refusalOfProject`) | `project_rules_test.dart`; `new_project_test.dart`: redix-api #107 R2 |
| A refusal under the send button comes into view, since on a phone it would fall below the screen | `patrol_test/projects/new_project_test.dart` |
| AC-52.1: a waiting or rejected project offers nothing, its role counting only once approved | `projects_test.dart`: AC-52.1 |
| Only `approveProjects` sees Registered projects | `shared_settings_test.dart` |
| Approve, and Reject with a reason | `registered_projects_test.dart` |
| AC-52.2, redix-api #107 R2, R4: a rejection's reason empty (`registered.reasonRequired`) or past the API's `projectReasonMaxLength` (`registered.invalidReason`) is refused in the dialog before anything is sent, one word for each, as the API answers them | `registered_projects_test.dart`: AC-52.2, redix-api #107 R2 |
| In the real app on CI, against the real API | `patrol_test/projects/new_project_test.dart`, `patrol_test/projects/approve_projects_test.dart` |
| redix-api #235 R1, R5: the projects registered come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the projects registered |

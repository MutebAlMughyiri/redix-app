[Documentation](../README.md) › UC-016

# UC-016: Manage partners

**What it is for:** keeping the list of a project's partners, and linking each to their login, so that person's capital is theirs to see (BR-31).
**Who uses it:** whoever holds `manageSettings` changes them, which is Finance. Each person reads the partners ticked for them among the tables on their Permissions (redix-api #184): every one until unticked; whoever manages the users all; a partner always their own.
**Issue:** redix-app #35; the API side is redix-api #34.

## Screens

The canvas draws Partners with capital, shares and movements (`Partners.dc.html`), which need the ledger. This use case builds the list of partners under the title Partners.

The project's home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Partners | `HomeScreen.partnersKey(id)` | Opens the screen below, listing the partners ticked for the person (redix-api #184). Someone else's own capital comes with UC-044 |

[Partners](../guide/partners.md), `PartnersScreen` at `/projects/:projectId/partners`:

| Element | `Key` | Does |
| --- | --- | --- |
| Add partner | `PartnersScreen.addKey` | Opens the dialog; shown with `manageSettings` |
| A partner's name | `PartnersScreen.nameKey(id)` | |
| Their login, or No login | `PartnersScreen.detailsKey(id)` | |
| Edit | `PartnersScreen.editKey(id)` | Opens the dialog; shown with `manageSettings` |
| The name, in the dialog | `PartnersScreen.partnerNameKey` | |
| The login, in the dialog | `PartnersScreen.loginKey` | A `MemberPicker`: one choice for no login, `MemberPicker.optionKey('')`, and one for each person in the project, `MemberPicker.optionKey(userId)`; the closed field shows the chosen one's name as `MemberPicker.optionKey(userId).label` |
| What the login is for, in the dialog | `PartnersScreen.loginHintKey` | |
| Save, in the dialog | `PartnersScreen.saveKey` | |
| Why refused, in the dialog | `PartnersScreen.dialogMessageKey` | |
| The list's states | `PartnersScreen.messageKey`, `emptyKey` | Could not read; no partners |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/partners` | Opening the screen, and after every change |
| `GET /projects/{id}/members` | Opening the screen with `manageSettings`, after the partners |
| `POST /projects/{id}/partners`, `.../{partnerId}` | Adding and editing |

## Rules and where they live

| Rule | Code | Test in `test/partners/partners_test.dart` |
| --- | --- | --- |
| Each partner shows their login, or that they have none | `PartnersScreen` | `each partner shows their login, or that they have none` |
| redix-api #109: adding names the partner and the capital item whose table they are, and sends no login when none is chosen | `PartnerDialog`, `ItemPicker`, `Partners.add` | `redix-api #109: adding names the partner and the capital item` |
| Adding with a login sends it, and says what it is for | `PartnerDialog`, `MemberPicker` | `adding with a login sends it, and says what it is for` |
| A refusal stays in the dialog | `ChangeDialog` | `a refusal stays in the dialog with its reason` |
| redix-api #107 R2: a name the naming rule refuses is refused in the dialog before anything is sent, with the API's word | `Partners`, `isNamed` | `partners_test.dart`: redix-api #107 R2 |
| Editing starts from the partner and renames them | `PartnerDialog`, `Partners.edit` | `editing starts from the partner and renames them` |
| Editing can give a login, and take it away | `Partners.edit` | `editing can give a login, and take it away` |
| A project with no partners says so | `ApiListBody` | `a project with no partners says so` |
| Seeing all capital without keeping the settings shows them with nothing to change | `Project.mayManageSettings` | `seeing all capital without keeping the settings shows them with nothing to change` |
| A finished project shows them with nothing to change (AC-04.1) | `Project.mayManageSettings` | `a finished project shows its partners with nothing to change` |
| Everyone in the project has a way in, each seeing their own line; each partner shows to whoever their table is ticked for (BR-31, redix-api #184) | `ProjectSettingsCard`, `PartnersScreen` | `partners_test.dart`: everyone in the project has a way in |
| A list that cannot be read says so | `ApiListBody` | `a list that cannot be read says so` |
| It fits 360 points wide in both languages (AC-N03) | `PartnersScreen`, `PartnerDialog` | `AC-N03` in `test/settings/account_test.dart` |

The real app runs on a real phone against the real API in `patrol_test/partners/partners_test.dart` and `patrol_test/money/partner_money_figures_test.dart`, one case per rule.

## Left to later use cases

| What | Use case |
| --- | --- |
| Capital movements, a withdrawn partner's status, and the movements the canvas lists | The capital movement use cases |
| Each partner's capital and share, and someone seeing only their own | UC-044 "Compute partner shares" |

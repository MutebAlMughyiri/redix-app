# REDIX app documentation

The mobile app of REDIX (Real Estate Development Intelligence): the field supervisor records expenses and invoices, the financial supervisor approves them and issues the reports. One Flutter app for Android, iPhone and Huawei, in Arabic and English.

| Page | Read it to |
| --- | --- |
| [User guide](#user-guide) | Learn what each screen is for and how to use it |
| [Architecture](ARCHITECTURE.md) | See how the app is built, where each thing lives, and how words, sessions and screens work |
| [Decisions](decisions.md) | Know why things are as they are |
| [Use cases](#use-cases) | Know what each part does, who may use it, and where each rule lives in the code |

The business behind every page is the [BRS](https://claude.ai/artifact/JJPc1nSe6ekignSgXUpYB4) (private link); the API's documentation is in the redix-api repo.

## User guide

| Screen | Who sees it |
| --- | --- |
| [Sign in](guide/sign-in.md) | Everyone not signed in |
| [Projects](guide/projects.md) | Everyone, by their role in each project |
| [Home](guide/home.md) | Everyone, for the projects they have access to |
| [Settings](guide/settings.md) | Everyone signed in |
| [Users](guide/users.md) | Project managers |
| [Permission requests](guide/permission-requests.md) | Everyone asks; whoever holds approvePermissionRequests or rejectPermissionRequests answers |
| [Register a project](guide/register-a-project.md) | Everyone signed in; the admin approves |
| [Join a project](guide/join-a-project.md) | Everyone signed in asks; whoever holds approveJoinRequests or rejectJoinRequests answers |
| [Payment methods](guide/payment-methods.md) | Whoever does a project's finance |
| [Accounts](guide/accounts.md) | Everyone in the project; whoever does its finance changes them |
| [Suppliers](guide/suppliers.md) | Everyone in the project; whoever does its finance changes them |
| [Choosing a supplier](guide/supplier-picker.md) | Whoever enters an expense or a contract |
| [Add an entry · إضافة قيد](guide/add-expense.md) | Whoever enters expenses in the project |
| [Contracts](guide/contracts.md) | Everyone in the project; whoever does its finance changes them |
| [Contractor payment](guide/contractor-payment.md) | Whoever enters expenses in the project |
| [Waiting to sync](guide/waiting-to-sync.md) | Whoever enters expenses in the project |
| [Waiting for approval](guide/approvals.md) | Whoever does the project's finance |
| [Entries](guide/entries.md) | Everyone in the project |
| [Notifications](guide/notifications.md) | Everyone |
| [Sharing an invoice](guide/share-invoice.md) | Whoever enters expenses |
| [Documents](guide/documents.md) | Everyone in the project; whoever manages it keeps them |
| [Load the project file](guide/project-file.md) | Whoever holds «ملفات المشروع» |
| [Archive and retrieve a project](guide/archive-and-retrieve.md) | Whoever holds «ملفات المشروع» |
| [Reconciliation](guide/money.md) | Everyone reads; finance enters |
| [Revenue and the VAT statement](guide/revenue-and-vat.md) | Everyone reads; finance records |
| [The summary and the reports](guide/reports.md) | Everyone reads; finance issues; owner and finance export |

## Use cases

Numbered in build order; the same number in the API's documentation is the same slice of the app.

| Use case | What it does | Who |
| --- | --- | --- |
| [UC-001](use-cases/UC-001-setup.md) | The base: Arabic and English from the database, the theme, the first screen, the no-network screen | Everyone |
| [UC-002](use-cases/UC-002-sign-in.md) | Sign in with a code sent to the email, or with Google, and stay signed in | Every user |
| [UC-003](use-cases/UC-003-change-password.md) | Retired: no account has a password | |
| [UC-004](use-cases/UC-004-language.md) | Switch the app between Arabic and English in Settings | Every signed-in user |
| [UC-006](use-cases/UC-006-projects.md) | A project and its units: rename them, delete a unit nothing uses, and close the project when finished | Whoever does the project's finance |
| [UC-007](use-cases/UC-007-users.md) | Add people by their email, correct them and disable them | Project managers |
| [UC-008](use-cases/UC-008-project-roles.md) | Add people to a project and tick what each may do | Project managers |
| [UC-009](use-cases/UC-009-follow-permissions.md) | Show each person the controls their role allows in each project | Everyone |
| [UC-010](use-cases/UC-010-projects-and-default.md) | Choose a project after sign-in, see it by your role in it, and set a default | Everyone |
| [UC-011](use-cases/UC-011-biometrics.md) | Sign in with a fingerprint or face instead of a code | Everyone, for this phone |
| [UC-012](use-cases/UC-012-categories-and-items.md) | A project's main categories, items and tables: set up and shown on REDIX's web site alone; the app offers the active ones at entry | Whoever records entries |
| [UC-013](use-cases/UC-013-item-columns.md) | A project's columns: set up and shown on REDIX's web site alone; the app asks the ones a table ticks at entry | Whoever records entries |
| [UC-014](use-cases/UC-014-payment-methods-and-vat.md) | Keep a project's payment methods | Whoever does a project's finance |
| [UC-015](use-cases/UC-015-accounts-and-custodies.md) | Define a project's accounts and custodies, and show each custodian what they hold | Whoever does a project's finance changes; everyone sees |
| [UC-016](use-cases/UC-016-partners.md) | Retired: a partner is a table of رأس المال, an ordinary sheet (redix-api #193) | - |
| [UC-017](use-cases/UC-017-suppliers.md) | Keep a project's supplier register clean | Whoever does a project's finance changes; everyone with access reads |
| [UC-018](use-cases/UC-018-pick-a-supplier.md) | Find a supplier by name or VAT number, and pick it | Whoever enters an expense or a contract |
| [UC-019](use-cases/UC-019-quick-add-supplier.md) | Add a missing supplier without leaving what is being entered | Finance and Field |
| [UC-020](use-cases/UC-020-contracts.md) | Record and follow what each contract promises | Whoever does a project's finance changes; everyone with access reads |
| [UC-021](use-cases/UC-021-capture-invoice.md) | Photograph an invoice, cropped and under 1 MB, and keep a contract's document | Whoever may enter an expense; Finance for a contract |
| [UC-022](use-cases/UC-022-expense-details.md) | Add an entry to any table, a purchase or a contractor payment, and send it or save it as a draft (redix-app #84) | Finance and Field |
| [UC-024](use-cases/UC-024-invoice-qr.md) | Retired: an invoice's date, total and supplier are typed (redix-api findings row 303) | Nobody |
| [UC-025](use-cases/UC-025-expense-without-invoice.md) | Retired: every expense's file is optional (redix-api #96) | Nobody |
| [UC-026](use-cases/UC-026-credit-note.md) | Record money coming back: a credit note, or a deduction | Whoever enters an expense |
| [UC-027](use-cases/UC-027-contractor-payment.md) | Pay against a contract's table and see the effect before saving | Whoever enters an expense |
| [UC-029](use-cases/UC-029-offline.md) | Record entries without a network, and send them when it returns | Whoever enters expenses in the project |
| [UC-031, UC-032](use-cases/UC-031-approvals.md) | Review what waits, and approve or reject it | Whoever does the project's finance |
| [UC-033, UC-034, UC-035, UC-037](use-cases/UC-033-entries.md) | See entries, search and filter them, fix them, and remove an approved one | Everyone in the project |
| [UC-036](use-cases/UC-036-notifications.md) | See what you were told, and open it | Everyone |
| [UC-038, UC-039, UC-046](use-cases/UC-038-share.md) | Share a file to the app, and attach it or start an expense with it | Whoever enters expenses |
| [UC-049, UC-050, UC-051, UC-063](use-cases/UC-049-summary-and-reports.md) | The summary on the home, an item's report, the contracts, completion and cost | Everyone in the project |
| [UC-053, UC-059](use-cases/UC-053-reports.md) | Issue and read the periodic report; print or share any report | Everyone reads; finance issues |
| [UC-047, UC-056](use-cases/UC-047-revenue-and-vat.md) | Take the VAT statement's workbook; revenue is entered from Add entry | Everyone reads; finance records |
| [UC-040 to UC-041](use-cases/UC-040-money.md) | See balances and reconcile; record money into رأس المال | Everyone reads; finance enters |
| [UC-066](use-cases/UC-066-register-a-project.md) | Register a project from the project list, and approve it | Anyone signed in registers; only the admin approves |
| [UC-062](use-cases/UC-062-sign-out.md) | Sign out of this phone | Every signed-in user |
| [UC-064](use-cases/UC-064-documents.md) | Keep a project's documents, any file, in optional groups | Everyone reads; addDocuments keeps and deleteDocuments removes |
| [UC-070](use-cases/UC-070-timeouts.md) | Give up on a request with no answer after the time the API decides | Nobody chooses it |
| [UC-071](use-cases/UC-071-load-a-project-file.md) | Export a project's tables to a file, and import one, which only adds | Whoever holds `exportProjectFile` or `importProjectFile` |
| [UC-072](use-cases/UC-072-add-entry-from-the-launcher.md) | Add an entry from the app's icon and the home-screen widget, which also lists the latest entries | Everyone who records entries |
| [UC-074](use-cases/UC-074-templates.md) | Retired: templates, replaced by export and import (UC-071) | - |
| [UC-075](use-cases/UC-075-join-a-project.md) | Join a project by its UUID, which whoever holds approveJoinRequests approves with ticks; More info copies the UUID | Everyone signed in asks; `approveJoinRequests` or `rejectJoinRequests` decides |
| [UC-076](use-cases/UC-076-tell-the-days-withdrawals.md) | The bell tells the day's withdrawals at each person's time and opens the entries entered that day; the time is set in Shared settings | Everyone in a project |
| [UC-077](use-cases/UC-077-email-the-notices.md) | Each person chooses which notices also reach them by email, in Shared settings; the bell welcomes a person added to a project | Everyone with an account |

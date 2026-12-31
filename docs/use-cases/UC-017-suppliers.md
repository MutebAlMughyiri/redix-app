[Documentation](../README.md) › UC-017

# UC-017: Manage suppliers

**What it is for:** keeping a project's supplier register clean: adding, changing and disabling suppliers, and seeing which wait for approval.
**Who uses it:** `addSupplier`, `editSuppliers` and `disableSuppliers` each work their own choice, which Finance holds (redix-api #208 R3). Every member reads it (`seeSuppliers`).
**Issue:** redix-app #36; the API side is redix-api #35.

## Screens

The canvas draws the supplier picker (`SupplierPicker.dc.html`), which is UC-018. It has no screen for the register, so this one is built from the same parts as Accounts.

The project's home, `HomeScreen`:

| Element | `Key` | Does |
| --- | --- | --- |
| Suppliers | `HomeScreen.suppliersKey(id)` | Opens the screen below, for everyone with access |

[Suppliers](../guide/suppliers.md), `SuppliersScreen` at `/projects/:projectId/suppliers`:

| Element | `Key` | Does |
| --- | --- | --- |
| Add supplier | `SuppliersScreen.addKey` | Opens the dialog; gray without `addSupplier` |
| A supplier's name | `SuppliersScreen.nameKey(id)` | |
| That it is disabled or pending approval, and its VAT number or that it has none | `SuppliersScreen.detailsKey(id)` | |
| A supplier's menu | `SuppliersScreen.menuKey(id)` | Always there: Edit (`editSuppliers`), Disable or Enable (`disableSuppliers`), each gray with its reason without it or in a finished project (redix-api #208 R12) |
| Edit, Disable, Enable, in the menu | `SuppliersScreen.editKey`, `disableKey`, `enableKey` | |
| The name, in the dialog | `SuppliersScreen.supplierNameKey` | |
| The VAT number, in the dialog | `SuppliersScreen.vatNumberKey` | Arabic digits are sent as Western ones |
| The mobile, in the dialog | `SuppliersScreen.mobileKey` | |
| Save, in the dialog | `ChangeDialog.saveKey` | |
| Why refused, in the dialog | `ChangeDialog.messageKey` | |
| The list's states | `ApiListBody.messageKey`, `emptyKey` | Could not read; no suppliers |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{id}/suppliers?text=&before=` | Opening the screen, after every change, a search, and scrolling to the end of a full page (redix-api #235) |
| `POST /projects/{id}/suppliers`, `.../{supplierId}`, `.../{supplierId}/disable`, `.../enable` | Adding, editing, disabling and enabling |

## Rules and where they live

| Rule | Code | Test in `test/suppliers/suppliers_test.dart` |
| --- | --- | --- |
| Each supplier shows its VAT number | `Supplier.detailsIn` | `each supplier shows its VAT number` |
| A supplier pending approval is marked, and one with no number shows none | `Supplier.detailsIn` | `a supplier pending approval is marked, and one with no number shows none` |
| Adding sends only what was filled in | `Suppliers.add` | `adding sends the name and the VAT number, and only what was filled in` |
| Arabic digits are sent as Western ones | `westernDigits`, `Suppliers` | `a VAT number and a mobile typed in Arabic digits are sent in Western ones` |
| BR-16, redix-api #107 R2, R8: what the API's refusalOf would refuse is refused before anything is sent, with its word and in its order: a name the naming rule refuses, a VAT number of anything but digits or past `vatNumberMaxLength`, a mobile `isAcceptableMobile` refuses, as a person's | `Suppliers._refusalOf`, `isNamed`, `isAcceptableMobile` | `suppliers_test.dart`: BR-16, redix-api #107 R2 |
| BR-16: the VAT number may stay empty, which is no number, and there is no switch for it (AC-06.2) | `VatNumberField`, `Suppliers` | `BR-16: a supplier is sent with its VAT number left empty` |
| An invalid number stays in the dialog with the rule (AC-06.1) | `ChangeDialog` | `an invalid VAT number stays in the dialog with the rule` |
| A number another supplier holds is refused, naming it (AC-06.1). **Retired 24 Nov 2026:** two suppliers may share a VAT number (the owner, redix-api #107 D1) | - | - |
| Editing starts from the supplier and changes it | `SupplierDialog`, `Suppliers.edit` | `editing starts from the supplier and changes it` |
| Editing a supplier with no number shows it empty | `SupplierDialog` | `editing a supplier with no number shows its VAT number empty` |
| A supplier has no usual item: the dialog asks none and sends none (redix-api findings row 446, the owner, 5 Dec 2026) | `SupplierDialog`, `Suppliers` | `a supplier has no usual item: the dialog asks none and sends none (findings row 446)` |
| Disabled, it stays on the list, marked, and can be enabled (BR-15) | `SupplierRow` | `a disabled supplier stays on the list, marked, and can be enabled` |
| The general cash supplier stays active, and the refusal says why; no menu in the app has a disabled entry with a reason, so the refusal is what shows | `showRefusalOf`, the word `suppliers.generalCashSupplier` | `the general cash supplier stays active, and the refusal says why` |
| A project with no suppliers says so | `ApiListBody` | `a project with no suppliers says so` |
| A member who only sees the suppliers finds nothing to change, each ⋮ holding its choices gray (redix-api #208 R12) | `Project.refusal` | `redix-api #208 R12: a member who only sees the suppliers finds nothing to change, each ⋮ holding its choices gray` |
| A finished project shows it with nothing to change (AC-04.1) | `Project.refusal` | `redix-api #208 R12: a finished project shows its register with nothing to change, each ⋮ holding its choices gray` |
| A list that cannot be read says so | `ApiListBody` | `a list that cannot be read says so` |
| It fits 360 points wide in both languages (AC-N03) | `SuppliersScreen`, `SupplierDialog` | `AC-N03` in `test/settings/account_test.dart` |
| redix-api #235 R1, R5: the suppliers come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry; the search and the filters ask the API, which keeps the rows of every page | `PagedList`, `NextPageOnScroll`, `NextPageRow` | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the suppliers |
| redix-api #235 D6: a next page whose last row the list no longer holds reads the list again from its first page | `ApiList.more`, `ListChanged` | `test/ui/paged_lists_test.dart`: redix-api #235 D6 |
| redix-api #235 D7: a search asks the API, which finds a row of a page not read yet; one it finds nothing for says there is none | `PagedList.search` | `test/ui/paged_lists_test.dart`: redix-api #235 D7: a search asks the API; a search the API finds nothing for |
| redix-api #235 D7: with no network, a list opened again shows the first page it kept, and no row of a page after it | `KeptCopies.keepsCopyOf` | `test/ui/paged_lists_test.dart`: redix-api #235 D7: with no network, two tests |

The real app runs on CI's Android emulators against the real API in `patrol_test/suppliers/suppliers_test.dart`, one case per rule.

## Left to later use cases

| What | Use case |
| --- | --- |

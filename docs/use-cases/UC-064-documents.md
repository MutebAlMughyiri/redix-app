[Documentation](../README.md) › UC-064

# UC-064: Keep a project's documents, any file, in optional groups

**What it is for:** keeping a project's papers with it: drawings, permits, quantities, anything under 25 MB, each under a name, and in a group when one is given (redix-api #92, in place of المخططات).
**Who uses it:** everyone in the project reads and downloads them; whoever holds `addDocuments` keeps them and `deleteDocuments` removes them, while the project is open (redix-api #208 R3); a contract's document also takes `attachContractDocuments` (D5).
**Issue:** redix-app #77; the API side is redix-api #81 and #92.

## Screen

`DocumentsScreen` at `/projects/:projectId/documents`, opened from **Documents** on the project's card ([guide](../guide/documents.md)):

| Element | `Key` | Does |
| --- | --- | --- |
| Add a document | `DocumentsScreen.addKey` | Opens the form; gray without `addDocuments` or on a closed project |
| Its name, its group, its file | `DocumentsScreen.nameKey`, `groupKey`, `fileKey` | The form; the group offers the groups already used |
| A document | `DocumentsScreen.documentKey(id)` | Opens it: a picture to zoom into, any other file handed to the phone by its own name |
| A group's heading | `DocumentsScreen.groupHeadingKey(group)` | Documents in no group come first, with no heading |
| Download | `DocumentsScreen.downloadKey(id)` | Keeps the file in the phone's Download folder |
| The red bar | `DocumentsScreen.documentKey(id).bar` | Inside a document's card, for whoever may remove it (redix-app #88) |

## API calls

| Call | When |
| --- | --- |
| `GET /projects/{projectId}/documents?text=&before=` | Opening Documents, after every answer, a search, and scrolling to the end of a full page (redix-api #235) |
| `GET /projects/{projectId}/documents/groups` | Opening Add document: every group, read whole to pick from (redix-api #235 D4) |
| `POST /projects/{projectId}/documents` | Keeping the document: its file, with its name and group beside it in one request |
| `DELETE /projects/{projectId}/documents/{documentId}` | A swipe |
| `GET /projects/{projectId}/attachments/{attachmentId}` | Opening or downloading a document |

## Rules and where they live

| Rule | Code | Test |
| --- | --- | --- |
| Everyone opens the documents, those in no group first with no heading, then each group under its name | `DocumentsScreen` | `documents_test.dart`: UC-064: everyone opens the documents |
| A file that is not a picture is handed to the phone by its own name, a PDF included (findings row 158) | `AttachmentScreen`, `FileKind`, `PhoneFiles.shareFile` | `documents_test.dart`: UC-064: a file that is neither a picture nor a PDF; UC-064: a PDF is handed to the phone by its own name too |
| Any file is kept under a name and a group, sent together; no group is sent empty | `Documents.add` | `documents_test.dart`: UC-064: the manager keeps any file; UC-064: a document with no group |
| redix-api #107 R2, R8: what the API's Add would refuse is refused before anything is sent, with its word and in its order: a name empty or past `documentNameMaxLength`, a group past `documentGroupMaxLength`, a file past `fileLimitBytes` | `Documents.add`, `AppConfig.isTooLargeAFile` | `documents_test.dart`: UC-064, redix-api #107 R2 |
| A document needs its file | `DocumentsScreen` | `documents_test.dart`: a document with no file is not kept |
| A swipe removes a document once confirmed in its row (redix-api #119), and the list says how; a short swipe springs back (redix-api #102) | `SwipeToRemove` | `documents_test.dart`: redix-api #102 R1, R4; redix-api #102 R5 |
| A closed project shows its documents with no Add and no Remove (AC-04.1) | `Project.refusal` | `documents_test.dart`: AC-04.1: a closed project shows its documents |
| redix-api #235 R1, R5: the documents come a page at a time, the person's number of rows (R9), and the page after the last row reads as the person scrolls to the end, with no button; a spinner while it reads, and why it could not with Retry; the search and the filters ask the API, which keeps the rows of every page | `PagedList`, `NextPageOnScroll`, `NextPageRow` | `test/ui/paged_lists_test.dart`: redix-api #235 R1, R5: the documents |
| redix-api #235 D4: Add document offers every group, those of documents on pages not read yet among them, read whole when it opens and not with the pages | `DocumentGroups`, `GET /projects/{projectId}/documents/groups` | `documents_test.dart`: redix-api #235 D4, two tests |

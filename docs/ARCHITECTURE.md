[Documentation](README.md) › Architecture

# Architecture

One Flutter app for Android and iOS, built from Flutter's own pieces: a `LocalizationsDelegate` for words, Material widgets themed from one seed color, `Key`s for every element.

```
lib/
  app_routes.dart           Where the app goes: the router over every feature's routes, the sign-in's and the share screen's among them, and where an address leads instead
  route_parts.dart          What a route's address carries, its parts, its query and its project, read the one way every feature's routes read it
  main.dart                 The app: its start, its theme, its languages, and what it reaches while closed
  accounts/
    account.dart            Where a project's money sits, as the API answers it
    account_dialog.dart     Asks for an account's name and who holds it, and for a new account its type, which is set once; no balance (redix-app #89)
    account_menu.dart       What can be done to an account, in its ⋮ menu; Delete is gray, saying why, once something names the account (BR-15)
    transfer_dialog.dart    Moves money from one active account to another (FR-23)
    account_history*.dart   The account history: its lines, their words and icons, the filters and the next page
    account_row.dart        One account: its type and who holds it, or that it is disabled, what it holds and a menu of what can be done to it, each choice gray without its permission
    accounts.dart           A project's accounts and cash custodies, and the one way to change them
    accounts_screen.dart    A project's bank accounts and cash custodies: every member sees them, and each change works with its own permission
    custody_card.dart       What the signed-in user holds, on the project's home: one card per account, and nothing for someone who holds none
    difference_band.dart    The reconciliation difference as a band, red while it is not zero (BR-08), on the summary and on Accounts
    offered_accounts.dart   What the signed-in user's entry may be paid from
    reconcile_screen.dart   What each account and custody really holds, with the total and the difference as they are typed
    reconciliation.dart     One account against the books
    reconciliation_card.dart What the accounts should hold, what they really held, and the difference, red while it is not zero
    account_type.dart       What kind of account holds a project's money (FR-22), as the API names it, each knowing its word
    account_routes.dart     The routes of a project's money: its accounts, their reconciliation, and the payment methods paying from them
  api/
    api.dart                The API's address, from the environment's config file: `config/dev.json` for automated runs, `config/qa.json` for the owner's own testing, `config/prod.json` for a release (redix-api #118); and the one place an answer is read: `jsonOf`, `answerOf`, `refusalOf`, `madeFrom`
    api_list.dart           A list the API owns, as it last answered, and the way to change it; for one read a page at a time, the next page after the last item shown, read once as the person scrolls to its end (redix-api #235), or on the home from Show more
    api_requests.dart       The one way the app calls the API: what it reads and sends as the signed-in person, renewed once after a refused access token, and before there is a session; the server's clock, the copies kept for offline and whether the API answers ride on it
    api_object.dart         Something the API owns, as it last answered, and the way to change it
    counts.dart             What the API counts of a list read a page at a time, by name: each filter's rows, the notifications not seen (redix-api #235 D7)
    gzipped_client.dart     Every request's body over 1 KB sent gzipped, a file compressed already as it is, by the rule the server follows both ways (redix-api #232)
    paged_list.dart         A list the API answers a page at a time: its first page as a screen opens, the next after the last item's key, and the search and the filter the API reads, from the first page again (redix-api #235)
  approvals/
    approval_card.dart      An entry waiting in the inbox: its box to tick it among those approved together, its details, its file, Reject and Approve
    approval_details.dart   What an entry waiting shows Finance: item, supplier, kind, its number and date, who entered it, a short account, description, amount
    approvals.dart          What waits for a decision in a project, and the way to decide it
    approvals_screen.dart   Finance's inbox: what waits, oldest first, to approve one at a time or many at once, or to reject saying why
    approval_history.dart   What was approved and rejected, by whom and when, a page at a time, as the HistoryList the other histories are
    approval_history_screen.dart السجل from the inbox's title bar: the approval history through HistoryView, filtered by kind of entry
    pending_approval.dart   An entry waiting for Finance's decision
    approval_history_kind.dart What a line of the approval history says was decided, each knowing its word and its icon (the owner, 12 Nov 2026)
    approvals_filter.dart   One of Approvals' filters (redix-api #183, #235 D7): everything that waits, the purchases, or the contractor payments
  attachments/
    attachment.dart         A picture or a PDF the API keeps for a project, as it answers it
    attachment_screen.dart  Opens a file a project keeps: a picture to zoom into, or any other file, a PDF included, handed to the phone by its name to open
    attachments.dart        Keeps a project's files on the API, for an entry or a contract to name
    entry_file.dart         The file picked for an entry, why it could not be, and its id once the API keeps it, so it is kept once however often the entry is sent
    file_kind.dart          What a kept file is, by its content type, and the icon that shows it: the one owner of "is it a picture or a PDF" for whatever opens or lists a file
    phone_files.dart        The phone's camera, files, printer and share sheet, as the app reaches them: the one place that touches them, so a test can stand in for hardware it does not have
    picked_file.dart        What the camera or the files gave: a file, nothing when the person went back, or why neither
    picture_compression.dart A picture must be smaller than this many bytes to be kept: 1 MB, as the API counts it
  auth/
    biometrics.dart         The fingerprint or face check
    code_countdown.dart     The line under a code that counts down how long it may still be typed, and says once it has expired
    code_way.dart           How a sign-in's code reaches the person: an email's by email; a mobile's by Telegram where the instance has its bot, else by its email (redix-api #215)
    email_code.dart         Whether what was typed can be a code REDIX mails, and it in Western digits
    google_sign_in_button.dart Google's button under the code's, with «أو» above it, only where the instance offers it (redix-api #190 R20)
    google_signed_in_screen.dart Where REDIX's page after Google sends the phone back, on the build's own link: trades the code it brought for a session, then sign-in (redix-api #188)
    login_field.dart        The email or mobile a code is sent to, with the fingerprint or face beside it on a phone that can unlock
    permission.dart         What the API says a user may do, named as the API names it
    server_clock.dart       The server's clock as the phone knows it, so a phone whose clock is wrong still dates an entry by the server's day (redix-app #107)
    session.dart            The signed-in session: the tokens the API issued, kept only in the Keychain or Keystore, renewed one after another, and the fingerprint or face lock that opens it, handing ApiRequests its token; the person's own settings are its MySettings
    sign_in.dart            The ways into the session: a code by email or Telegram, and a Google account; each sends through Session, which opens from the answer and keeps the tokens
    sign_in_agreement.dart  The line under Send code: signing in agrees to the terms of use and the privacy policy, each a link (redix-api findings row 441)
    sign_in_code_screen.dart The sign-in code, by email or Telegram: where it went, its four digits, another code after a minute
    sign_in_screen.dart     The sign-in screen: an email or a mobile, the code asked for, the fingerprint beside it, Google under it, with the language choice at the top so it can be read before signing in
    telegram_first_time.dart By Telegram, under where the code went: what to do the first time, and the button that opens REDIX's bot (redix-api #215 R19)
    permission_group.dart   The group of ticks a permission sits under, named as the API names it, in the order of the home tiles (redix-api #208 R15)
  config/
    app_config.dart         The configurable values the API keeps: how long a request waits for its answer, and later anything else made configurable
    local_config.dart       What this phone keeps of its own choices, one key each, read once at start (redix-app #91)
    network_inspector.dart  Whether this build keeps every call to the API in Netoscope, as its config file says: qa's does, dev's and prod's do not (redix-app #119)
    limit.dart              A limit the API's checks hold to, which `GET /config` answers under its [key] (redix-api #107 R8)
    store.dart              A store a phone updates REDIX from, whose page `GET /config` answers under its key, and which one this phone updates from (redix-app #139)
  contracts/
    contract_figures.dart   What the chosen contract stands at with this payment, before it is saved: its value, what was paid, what waits, what remains after it, and the alert of an overrun
    contract.dart           A contract of a project, as the API answers it
    contract_card.dart      One contract: its name, item and unit, how it stands, its value, paid and remaining, with a bar of how much is paid and a menu of what can be done to it
    contract_dialog.dart    Asks for a contract's name, item and terms; no contractor (redix-api #197, #200)
    contract_heading.dart   The top of a contract's card: its name, item and terms, notes, why it opens nothing, and how it stands as a chip
    contract_progress.dart  How far a contract is paid, on its card: its value, paid and remaining, what waits for approval, and its bar
    contract_standings.dart The contracts the signed-in user sees, each with what it paid and what remains, for Add entry's figures (redix-api #225 row 637)
    contracts.dart          A project's contracts, and the one way to change them
    contracts_screen.dart   A project's contracts: every member follows each one's value, paid and remaining, and each change works with its own permission
    contract_filter.dart    Which contracts the screen shows, each knowing its word and which contracts it keeps
    contract_routes.dart    The routes of a project's suppliers and the contracts made with them
  documents/
    documents.dart          A document kept for the project: any file under a name, in a group when one was given
    documents_screen.dart   A project's documents: each group under its name, those in none first
    document_dialog.dart    Adds a document to the project: its name, its group and its file (UC-064)
  entries/
    entry_description_dialog.dart «تعديل الوصف»: an entry's description alone, changed whatever it stands at, an approved one too (AC-50.2)
    opened_entry_actions.dart What an entry read only offers at the bottom of Add entry: edit, approve, send a draft, remove asked in place (redix-api #148)
    add_entry_fields.dart   The fields Add entry asks under the table chosen, one for each column the table ticks, each putting what is typed or chosen into the form
    add_entry_form.dart     What Add entry holds of an entry: the values typed and chosen, what stops it being sent as it stands, and the body sent for it
    add_entry_keys.dart     The keys of Add entry and of the parts it is built of, apart from the screen so each part reads them without importing it
    add_entry_screen.dart   إضافة قيد: one form adds an entry to any table, an expense's or a revenue item's, asking every entry the same things and each table only its own (redix-api #110); it also opens an entry read only, as it was filled, with what can be done to it (redix-app #90)
    add_entry_button.dart   «إضافة قيد» at the top of a report screen, once: it opens Add entry kept to the screen's tables, gray with the reason when there is none (redix-api #228)
    entries_screen.dart     A project's entries: each person's own, or all of them, searched and filtered on the API a page at a time, the next as the list scrolls to its end, and what can be done to one
    entries_count.dart      How many entries a search keeps of those the person sees, «عدد القيود: 12 من 48», read apart so the list never waits for it
    entry_filter.dart       What the search of a project's entries asks the API to keep: what was typed, whose, which kinds, where they stand and when
    entry_link_screen.dart  Where a shared entry's link, or a notification about an entry, lands: Approvals on it for whoever may decide it, otherwise its sheet
    entry_share.dart        An entry as text for any app the phone shares to, ending in its link
    entry_recording.dart    Records a project's entries on the API through one route, whatever their table, or keeps them in the outbox while there is no network
    entry_kind.dart         What an entry is, named as the API names it, with the word key that names it: the one owner the filter, the entries list and Approvals read
    entry_row.dart          An entry on a list, and how an entry is called by its number, «قيد 312» (redix-api #128)
    entry_attachment.dart   A file an entry holds, as its page lists it: its role, name, type and when it was sent (redix-app #115)
    entry_attachment_role.dart What a file is to its entry, with the word that names it on the entry's page
    entry_status.dart       Where an entry stands, named as the API names it, and the color that marks it (redix-app #90)
    entry_tables.dart       One table an entry may go into, and what it asks beyond every entry
    entry_card.dart         An entry on a list: what it was for, how much, who entered it when someone else did, and its number
    swipeable_entry_card.dart An entry on the project's list: tapping it opens it read only, and swiping it removes it where the person may
    latest_entries.dart     The project's entries on its home: the newest by anyone, as many at a time as Settings chooses, a search beside the heading, and Show more for as many again, the home's one way to its next page, so scrolling it reaches the Project settings under the entries (the owner, 31 Dec 2026)
    movement_type.dart      Whether an entry's amount is added to its table or taken out (redix-api findings row 517 R3)
    newest_entries.dart     The one owner of reading entries a page at a time: the home's newest, each next page reading as many again
    opened_entry.dart       The entry a page opened, read by its id as the lists show it, whichever list opened it: where it stands, sending, removing and restoring it (findings row 201)
    project_entries.dart    A project's entries, newest first: everyone who reads the project sees them all, and only their own drafts
    searched_entries.dart   The Entries screen's search: the newest entries with what was typed and chosen sent to the API, a page at a time
    saved_entry.dart        An entry as the API keeps it, whatever its table, with every file it holds, read to fill Add entry when it is changed and to list its files
    table_picker.dart       The field that chooses the table an expense goes into, opening a sheet of every table on offer: by category, each item with its tables and contracts, with a search over the items' and the tables' names
    table_sheet.dart        The sheet TablePicker opens: the tables an entry may go to, searched by what is typed
    column_value_field.dart The field of one value's column, drawn from what the column holds: a required one is marked
    entry_date.dart         Asks for an entry's date in project, from current: within its period and not in the future
    invoice_section.dart    The file of a new expense, its invoice or its receipt: its picture, and the ways to take it again or pick it from the phone's files
    payment_choice.dart     What a person chose to pay an entry from, and how
    payment_method_field.dart How an entry was paid, where a column holds it: the active payment methods
    account_field.dart      The account an entry moves money through, where a column holds it: an expense offers only what the signed-in user may pay from, and its method pays from
    entry_routes.dart       The routes of a project's entries: the home with Add entry under it, the entries, an entry's link, a kept file, what waits to be sent, and the approvals
  history/
    history_list.dart       A history, newest first, a page at a time: of every thing it covers or one, everyone's lines or one person's, and those holding what was typed
    history_view.dart       The one look of every history: the search line, its filters (a thing and a person: everyone, «أنا», each member), the lines and المزيد
    project_history.dart    «سجل المشروع»'s lines (what was done, to what, its name and what else it names), as the HistoryList every history is
    project_history_screen.dart «سجل المشروع» from Project settings, for whoever holds seeProjectHistory: every action in the project, filtered by kind and person
    my_history.dart         «سجلي»'s lines: what happened to one's own login, and who did it
    my_history_screen.dart  «سجلي» from Settings: one's sign-ins, fingerprint and details, filtered by kind
    history_action.dart     What a line of «سجل المشروع» says was done, each knowing its word and its icon (redix-api #86, D5)
    history_area.dart       What a line of «سجل المشروع» or «سجلي» is filtered under, each knowing its word (redix-api #86)
    history_thing.dart      What a line of «سجل المشروع» says it was done to, each knowing its word (redix-api #86, D5)
    login_history_kind.dart What a line of «سجلي» says happened to one's login, each knowing its word and its icon (redix-api #86, R9)
    history_routes.dart     The routes of the histories: an account's, the approvals', the project's, and the signed-in user's own
  format/
    date_format.dart        A date as the app shows it, in both languages: Gregorian dd.MM.yyyy; a moment the API sends, kept in UTC (momentOf) and shown on its project's clock (Project.clockOf), as the web shows it (findings row 418); with no project open, as from the project list, on the phone's own (Project.none, the owner, 29 Dec 2026)
    number_format.dart      A number as a person types it: no separators, and as few decimals as it needs, at most two, so 15 is 15 and 7.5 is 7.5
    parts_line.dart         The non-empty parts of a line joined by a middle dot, the one way a row writes its details
  home/
    summary_card.dart       The project's figures at a glance: what waits for approval, the surplus, the completion, the reconciliation difference, and the revenue and expenses totals, each opening to its categories with their totals; a category opens nothing
    home_screen.dart        The home of the open project: the project, with what the user's permissions allow in it
    home_title.dart         The home's title: the project's name, and under it what the signed-in user is called in it
  join_requests/
    join_project_screen.dart «الوصول لمشروع قائم» (UC-075): the UUID of a project to type or paste, and the request it sends
    join_request_row.dart   One of the person's requests to join a project, under the project list: waiting, or rejected and why, with Withdraw or Dismiss (UC-075 D4)
    join_requests.dart      A person's requests to join a project they know only by its UUID (UC-075): waiting, or rejected and why
    join_request_screen.dart A join request's approval (UC-075): who asks, then New user's role name and ticks
    join_requests_screen.dart «طلبات الانضمام» (UC-075), from the Project settings card: each request waiting, to approve or reject
    joiners.dart            Someone asking to join a project by its UUID, as whoever holds seeJoinRequests sees them (UC-075): who, and when
  launcher/
    launcher_add_entry.dart REDIX outside the app: «إضافة قيد» on the icon's menu and the home-screen widget, with the latest entries under its button, whose every tap opens the one link /add-entry (redix-app #86); the widget itself is android/app/src/main/kotlin/redix/AddEntryWidget.kt, drawing what this saves
  legal/
    legal_page.dart         The two pages the API serves to anyone, opened in the phone's browser so the app keeps no second copy (redix-api #143)
  naming/
    naming.dart             Whether what was typed may name something of a project, as the API's naming rule takes it (redix-api #107)
  notifications/
    notification_opening.dart What a tap on a notification does, the same on its row in the bell and on its push (redix-app #52 R3)
    notification_row.dart   Something a person was told: its words come from kind, in their language
    notifications.dart      What the signed-in person was told
    notifications_bell.dart The way to what the person was told, counting what they have not seen
    notifications_screen.dart What the person was told, newest first
  offline/
    connection.dart         Whether the API answers, as the last request found, the word a failure says from it, and the oldest copy shown since it stopped (redix-app #93)
    folder_store.dart       Keeps files in the app's private folder on the phone
    kept_copies.dart        What the phone keeps of the API's answers for when the network is gone: which reads are kept, each with its moment, read back, all forgotten at sign-out (redix-api #148)
    local_store.dart        What this phone keeps outside the app's memory, in named files inside folders
    no_connection_line.dart The line over every screen while the API cannot be reached, with the time of the oldest copy shown (redix-app #93)
    outbox.dart             The entries waiting on this phone for the network
    outbox_card.dart        How many entries wait on this phone for the network, on the project's home, as a card that opens them (UC-029)
    pending_entry.dart      An entry waiting on this phone for the network
    project_sync.dart       Keeps on the phone what a project's screens read, so that an entry can be entered with no network
    waiting_screen.dart     What waits on this phone for the project: an entry the network has not taken yet, or one the API refused, which waits for its author
  payment_methods/
    payment_method.dart     A way a project pays, such as شبكة, as the API answers it
    payment_method_dialog.dart A payment method's name and a tick for each account it pays from (redix-app #109)
    account_ticks.dart      The accounts a payment method pays from, a tick each
    payment_method_row.dart One payment method: its name, whether it is disabled and a menu of what can be done to it, each choice gray without its permission
    payment_methods.dart    A project's payment methods, and the one way to change them
    payment_methods_screen.dart A project's payment methods: whoever keeps its settings adds, renames, disables and deletes them; one an expense was paid with is only disabled
  project_files/
    project_archive.dart    Takes a project's archive and retrieves one, and what the API answered a retrieve or its preview (UC-073)
    project_file_import.dart What importing a project file brings, as the API answers it
    project_file_loading.dart Exports a project's tables as a workbook and imports a project file (UC-071): pick the .json or .xlsx, say yes to what it adds, then the bar says what was brought in or the refused list opens
    project_file_refusal.dart One refusal of a project file's import, by where it is in the file, and whose word says why
    project_file_refusals_screen.dart What a project file's import refused: nothing saved, every part listed at once
    project_file_buttons.dart More info's project files: export the tables, import a file, archive and retrieve, each gray with why (UC-071, UC-073)
    archive_part.dart       What a retrieve's preview counts, now and after, each as the API names it (UC-073 D8)
    project_file_owner.dart Whose rule refused a part of a project file, as the API names it, each knowing the start of its words' keys: a refusal shows its owner's own word (redix-api #132 D14)
  push/
    push_service.dart       A service that reaches a phone while REDIX is closed, Google's and Huawei's, the one file that imports their packages (redix-app #52 R5)
    pushes.dart             The bell's notifications on the phone while REDIX is closed: keeps what reaches this phone on the session, and opens what a tapped push is about
  projects/
    project_cache.dart      Each project's owners the screens read, made the first time a screen asks and kept while the app runs
    default_project_toggle.dart Makes project the default project of session, or clears it when it already is, the one way the star and Settings both change it
    member.dart             Someone in a project, as a person choosing among them sees them
    member_picker.dart      Chooses someone in a project, or nobody, as a list of choices with every name in full
    members.dart            The active people of one project, for choosing who holds something in it
    new_project_screen.dart The form that registers a project: its name, its start date and its units
    project.dart            A project as the API answers it, with its units
    project_rules.dart      Why a project as typed cannot be started, as the API's newProject answers it, so the form refuses before it sends (redix-api #107)
    project_settings_card.dart Every button of the open project, four to a page, swiped sideways and going round, with a dot for each page; the four used most first; each gray, saying why, without its permission (redix-api #208 R1)
    settings_page_dots.dart The dots under Project settings' pages, one for each, the page shown a longer dot
    project_choice.dart     One project on the list: its name, units and its status
    project_status_chip.dart Where a project stands, as a chip: the project list and More info draw the same one
    project_info_screen.dart More info (معلومات المشروع, redix-api 93): the project's own record on one page, its name, start date, status, units and description
    description_section.dart More info's description: its heading, the field and Save, gray for whoever may not describe the project
    location_line.dart      More info's location: Open in maps once a map link is kept, or that none is, with its menu (redix-api #194)
    project_id_line.dart    More info's UUID, which someone types to ask to join, and Copy UUID (redix-api #202 R4)
    sells_switch.dart       More info's «تفعيل البيع», gray without editProject (redix-api #229 D4)
    time_zone_line.dart     More info's time zone, its city and UTC offset, with its menu (redix-app #107)
    units_section.dart      More info's units: their heading with Add unit, then a row for each, or that there are none
    projects.dart           The projects, and the one way to change them
    projects_heading.dart   The project list's heading: choose a project, and what the list holds
    projects_screen.dart    The project list, the first screen after sign-in: the projects the user has access to, one to open, and the default project
    registered_project.dart A project waiting for the admin, as the API answers it: what is needed to decide, and nothing more
    refused_screen.dart     A project's screen opened by its address without its permission: only why, the permission it needs (redix-api #208 D15)
    registered_projects.dart What is waiting for the admin, and the one way to decide it
    registered_projects_screen.dart Registered projects: what is waiting for the admin, with the manager's details and a decision
    screen_needs.dart       The permissions each project screen asks, any one of them opening it, as the web's tabs ask them (redix-api #208 D15)
    unit_row.dart           One unit on More info: its name and, for whoever manages the open project, a menu to rename it and a swipe that removes it
    time_zones.dart         The time zones a project may be in, as the API offers them, Saudi Arabia first (redix-app #107)
    project_status.dart     Where a project stands, as the API says it (FR-04), each knowing its word so no reader needs to tell them apart
    project_routes.dart     A project's own screens' routes: the shared settings, its information and documents, opening, joining or registering one, a project file's refusals, and why a screen cannot open
  reports/
    summary.dart            One item's total, one category's, and the project's figures
    item_report.dart        An item's report: its tables' columns and each purchase or payment under them, as the API prints them (redix-api #129)
    item_report_screen.dart One sheet: each of its tables, with its share when the sheet calculates it, a contract's with its value, paid and remaining
    periodic_report_screen.dart One periodic report as it was issued: what everyone may read, and its files for whoever may export them
    periodic_reports.dart   A periodic report issued
    quarter_picker.dart     A quarter chosen by its year and its number, each as chips, from the year firstYear to this one
    report_files.dart       Gets a report's or a document's file from the API and saves, shares or prints it on the phone: the one way any screen does so
    report_file_buttons.dart The buttons that get a report's files: the PDF, the workbook, printing (redix-api #148)
    reports_screen.dart     A project's periodic reports: the next one and those issued before
    item_reports_screen.dart المصروفات or الإيرادات, each its own button in Project settings: one side's categories, each with its total and share, opening on its items, each opening its report
    category_share.dart     A category's name and total over a bar of its share of its side
    vat_statement.dart      The VAT statement of a period as the API reckons it: its approved expenses, how many they are, their total and how many have no file (redix-app #113)
    vat_statement_screen.dart How a period is chosen
    waiting_figures.dart    What waits for approval, as two figures: expenses, which lower the surplus once approved, and revenue, which raises it
    year_chips.dart         A year chosen as chips, from this year back to firstYear
    file_handling.dart      What can be done with a report's file on the phone (FR-48)
    report_file_kind.dart   A kind of file a report comes as, and what can be done with it
    summary_side.dart       A side of a project's figures: what came in or what went out (deep review, 9 Nov 2026)
    report_routes.dart      The reports' routes: the list of reports, a side's items, a periodic report, an item's or a contract's report, and the VAT statement
  settings/
    appearance_choice.dart  Appearance in Settings: its heading and System, Light or Dark for this phone (redix-app #87, #97)
    biometrics_switch.dart  Fingerprint or face in Settings: its switch, and why it did not change when it did not (UC-011)
    default_project_sheet.dart The choice of the default project, from Settings: every project the user may open with a tick, the default one ticked
    email_choices.dart      Which of the bell's kinds also reach the person by email, and whether their address was ever proven (UC-077)
    emails_dialog.dart      Shared settings › «البريد الإلكتروني» (UC-077): what it is for and a switch for each kind
    my_email_dialog.dart    «بريدي», its first step: the new address, to which a code is sent (redix-api #127)
    my_email_code_dialog.dart «بريدي», its second step: the code, which makes the new address the email
    my_details_dialog.dart  «اسمي وجوالي»: the person's own name and mobile (redix-api #190)
    my_settings.dart        What the signed-in person keeps of their own, as their session says it: name, email, mobile, number of rows and default project, and the way to change each, through Session (redix-api #230)
    number_of_rows_dialog.dart Settings › Number of rows: how many rows each of the person's lists reads at a time, in the app and on the web (redix-api #235 R9)
    sign_out_button.dart    Sign out, in Settings' header beside its title: it asks first (UC-062)
    shared_settings_screen.dart Settings (الإعدادات), one screen: who is signed in, Switch project, the default project, the registered projects for the admin, the language, fingerprint or face, «اسمي وجوالي», «بريدي», «سجلي» and signing out
  sharing/
    share_screen.dart       What opens when a picture or a PDF is shared to the app: put it on any entry the person may handle, found in القيود's list and its search, or start a new entry with it
  structure/
    category.dart           A line of a side as the item picker offers it: a main category with its items, or an item standing alone
    item_picker.dart        The field that chooses an item, opening a sheet of what is on offer, by category, with every name in full
    item_table_kind.dart    What a table of an item is, as the API names it: a table or a contract
    offered_items.dart      What an entry of one side may choose from, by category
    project_column.dart     A column of the project, as the API answers it, and the choices it offers
    project_columns.dart    The project's columns, which Add entry asks as a table ticks them: the web sets them up and shows them (the owner, 7 Dec 2026)
    built_in.dart           Which of the two items built into every project an item is, as the API names it (redix-api #226 D11); [none] for every other item
    column_holds.dart       What a column holds (redix-api #193, R3), as the API names it, and what each accepts, sends and shows: a member that names none takes the constructor's default (redix-api #156)
    side.dart               The side of the summary an item is on (FR-38), as the API names it (redix-api #193 R21, #226 D0)
  suppliers/
    most_used_heading.dart  The title over the suppliers used most, in the picker, while its list leads with them (AC-43.1)
    quick_add_supplier_dialog.dart Asks for a missing supplier's name and VAT number, without leaving what is being entered
    supplier.dart           A supplier in a project's register, as the API answers it
    supplier_dialog.dart    Asks for a supplier's name, VAT number or that it has none, and mobile
    supplier_picker.dart    Picks a supplier from a project's register: a sheet that searches by name or VAT number, so free text never names a supplier, and adds a missing one without leaving what is being entered
    supplier_row.dart       One supplier: its name, what the register says about it and a menu of what can be done to it, each choice gray without its permission
    supplier_search.dart    What an entry may pick from a project's register: what the API finds for what was typed
    suppliers.dart          A project's supplier register, and the one way to change it
    suppliers_screen.dart   A project's supplier register: every member sees it, and each change works with its own permission
    vat_number_field.dart   Asks for a supplier's VAT number, which may stay empty, and names the supplier already holding a number that was refused
    supplier_status.dart    Where a supplier stands, as the API names it
  ui/
    app_color.dart          Every color the app shows, named for what it is for (a refusal, something quiet, a card's frame, an entry waiting) and taken from the theme; the one place a color is chosen
    app_gap.dart            Every gap between two things one under or beside the other, by its size (redix-api #230)
    act_once.dart           One action at a time: a button stays gray until its action ends, so a double tap cannot act twice
    app_theme.dart          The app's look, light and dark, grown from AppColor.seed (redix-app #87)
    app_version.dart        The installed app's version, at the foot of the sign-in screen and of Shared settings (redix-app #124)
    amount_line.dart        A label with its amount at the end of the line, each in the style the screen wants
    api_list_body.dart      The body of a screen that shows an ApiList: why it could not load with a way to try again, loading, empty, or its items, which are read again when pulled down
    api_object_body.dart    What shows something the API owns: why it could not load with a way to try again, or what builder draws from it
    arabic_spelling.dart    The letters a person may write either way, as `ArabicSpelling` on the API treats them, and what was typed as the API is asked it
    busy.dart               A spinner over the screen while a file is picked, read or sent, removing itself once the work ends
    bottom_button.dart      A screen's main action: one full-width filled button at its bottom, the same on every screen
    change_dialog.dart      A dialog that sends a change: it closes once saved, and a refusal stays in it with what was typed
    confirm_dialog.dart     Asks before a change that deserves a second thought: what it applies to, what it means, and a red button to go ahead
    filter_line.dart        The one line of filters under a search line: a segmented choice, a chip on or off, a chip opening a list of many or of one, an action chip
    entry_field.dart        One typed field of an entry's form, the same on every kind of entry: text, or a number on the phone's number keyboard
    form_error.dart         A form's error: the line above its first field, brought to the top of the view when it appears (redix-app #98)
    form_button_style.dart  The one style of a form's full-width main button, which stays inside the form
    form_section.dart       One section of a long form: its children on a card, evenly spaced
    labelled_chips.dart     A choice among a few, drawn as chips under what is being chosen
    labelled_figure.dart    A figure with its label above it, sharing a row with others
    list_search.dart        What a list is searched by, on the phone or on the API, what its search line says and its filters, and how the phone matches what was typed
    list_rows.dart          The rows a list shows, each built only as it comes into view, and the row under them saying how the next page reads (redix-api #232 R12, #235 R5)
    load_failure.dart       Why something could not be read, and a way to try again: the one look a list and an object both show
    part_keys.dart          The keys of the parts inside a keyed element: its label, icon, title, subtitle and the field it is drawn as
    picker_field.dart       A field whose value is chosen elsewhere: it looks like a text field, shows what was chosen, and opens the choice when tapped
    picker_sheet.dart       Opens a sheet of choices, the same for every picker
    reasoned_button.dart    The one owner of a control drawn gray with why: a button that acts while its reason is empty, and otherwise stands gray saying it (redix-api #208 R1, D14)
    refusal_text.dart       A refusal or failure said in words, in the one refusal color
    reason_sheet.dart       Asks why, then does what needs a reason: its quick reasons, its saving, and the refusal it keeps on screen
    row_menu.dart           A row's ⋮ menu and its choices; each row lists its own
    row_stripe.dart         Rows one under another a shade apart: an odd row takes the scheme's next tone
    messages.dart           The key of the SnackBar saying the word wordKey: every message has its own key, made from what it says, so a test finds it by key
    notice_box.dart         A short notice in the screen's flow: the one look of a notice box
    next_page.dart          The next page of a list read a page at a time, asked as the person scrolls near the end, with no button, on every list but the home's entries, which keep Show more, and the row under the list: a spinner while it reads, why it could not with Retry (redix-api #235 R5)
    one_field_dialog.dart   Asks for one field: a name, for adding or renaming anything in a project, or a number, such as «رقم القيد»
    screen_title.dart       A screen's title in the app bar, with what it belongs to on a line beneath, so a long title on a narrow phone never cuts the name to a letter
    search_line.dart        The one search line, shown while its screen's search is open, ready to type, handing what is typed on once typing pauses for a list the API searches, its ✕ closing it and clearing what was typed; the filter line under it while open
    search_icons.dart       The search icon in a screen's title bar, and the filter icon beside it (redix-app #104, redix-api #148)
    search_scope.dart       One screen's search (redix-app #104, version 3): SearchScope over its Scaffold holds whether the line and the filters show and what is typed; SearchIcons in the title bar opens them, the filter icon filled while a filter is in use
    swipe_to_remove.dart    The one way a row is removed, and the one frame of a row that can be: an outlined card with a red bar inside its end edge where it may be removed, swiped from that edge toward its start past 40% of its width, once confirmed in its row (redix-api #119)
    title_bar_add.dart      The plus in a title bar, for what is added rarely, grayed without the permission
    typed_names.dart        Names typed one at a time under a heading, each added by its button and taken off by a swipe
  update/
    update_screen.dart      What a build below its instance's appMinimumBuild opens, and nothing else: why it must be updated, and the button to REDIX's page in the phone's store
  users/
    edit_user_dialog.dart   Corrects a user's name, mobile and email
    holding_ticks.dart      What a person will hold in a project, as New user ticks it and a join request's approval does (redix-api #106, #202 G2)
    new_user_screen.dart    The new user form: their email, and their name, role name and mobile if known
    permission_tick.dart    One permission as a tick: its name and what it allows
    permission_ticks.dart   Every permission of a project as a tick: the one list Permissions, صلاحياتي and the new-person form draw
    permission_request_screen.dart «طلب تغيير صلاحياتي»: a person ticks what they ask for and unticks what they give up, and says why (redix-api #112)
    permission_requests.dart A person's request to change their own permissions, and where it stands
    permission_requests_screen.dart «طلبات الصلاحيات»: every request waiting, to approve or to refuse saying why
    person_rules.dart       A person's details as the API's users rules keep them, so a form refuses before it sends (redix-api #107)
    table_ticks.dart        The project's tables as «الجداول» ticks them, in the order of the report (redix-api #106)
    my_permissions_screen.dart صلاحياتي, from the home: what the signed-in user may do in the project, ticked, read only
    user.dart               A person in a project, as the API answers them
    user_permissions_screen.dart What one person may do in one project: a tick for each permission, saved at once
    user_row.dart           One user on the list: their name, email, mobile and how many permissions they hold, a badge when inactive in this project, and a menu of what can be done to them
    users.dart              The people of one project, and the one way to change them
    users_screen.dart       The people of one project, for its manager: one row per user, with a menu to edit, tick permissions, and make them inactive in this project or active again
    permission_request_status.dart Where a permission request stands (redix-api #112)
    user_routes.dart        The routes of a project's people: its users and their permissions, the signed-in user's own permissions and request, and the requests to join it
  words/
    app_language.dart       The language the user chose, on the sign-in screen or in Settings, kept on the phone; empty while the app follows the phone's language
    language_switch.dart    The choice between Arabic and English, the same on the sign-in screen and in Settings, with the line that says why it could not switch
    no_words_screen.dart    Shown on a first start without a network, when the app has no words yet; it needs none, only an icon and a retry button
    word_getters.g.dart     generated by tool/sync_translations.dart from the API's words; never edited by hand: WordKey, one constant per word key, and WordGetters' getters reading through it
    words.dart              The words of the language in use, fetched from the API. The app's code names a word by WordKey's constant, never by its key typed as text (findings row 763); WordGetters gives one typed getter per key
    word_fill.dart          A word with places for values: the one way to fill them (redix-app #89)
test/                       widget tests, mirroring lib/; app_harness.dart owns the fake API and storage
patrol_test/                end-to-end tests on a real emulator, against the real API
config/                     one file per environment, naming the API's address
tool/
  sync_translations.dart    regenerates word_getters.g.dart, WordKey and the getters, from the database keys
  update_guide_images.dart  copies Patrol's screenshots into docs/guide/images
docs/                       these pages
```

## Words

The code holds a word's key, never its value. `Words.of(context).appTitle` reads the key `app.title` in the language in use.

1. `WordsDelegate` asks `Words.load` for the language in use: the one chosen in Settings (`AppLanguage`), else the phone's (Arabic for any language other than Arabic or English).
2. The phone keeps one language with its ETag. Kept words show at once and are refreshed in the background; another language is fetched from `GET /translations/{language}` first.
3. A first start without a network has no words: `NoWordsScreen` shows only an icon and a retry button, and a retry loads the words again.
4. Choosing a language in Settings fetches its words first; only then does `AppLanguage` keep the choice and tell `RedixApp`, which rebuilds in the new `locale`. Without a network nothing changes.
5. Each time words load, `WordsDelegate.onLoaded` hands them to `LauncherAddEntry`, which writes «إضافة قيد» on the icon's menu and the home-screen widget in the app's language (redix-app #86 R5).

## Session and screens

1. `main` reads the kept session (`Session.restore`) before the first frame, then renews it in the background with `POST /auth/refresh`. It renews again on its own when the app comes back to the screen (`RedixApp`'s `AppLifecycleListener`) and 30 seconds before the access token runs out (one `Timer`), and after each renewal `Projects` reads the list again, so a project the user was made inactive in leaves the screen (redix-api #126).
2. `go_router` sends every route to `/sign-in` while the session is closed, and away from sign-in once open; it listens to `Session.access`, so a sign-in or an ended session moves the screen at once, and nothing else does: a refresh of `go_router` rebuilds the open screens without the `extra` they were opened with (redix-api #126).
3. Every request made as the user goes through `ApiRequests` (`Session.requests`), which `Session` hands its access token and its renewal (findings row 756, the owner, 31 Dec 2026: each class does one job): it sends the access token, and on a `401` renews the session once and sends again. Renewals run one after another, because each replaces the refresh token the next one needs, and requests refused with one token renew once: those whose token a renewal already replaced send again with the new one (redix-api #232). Its connections stay open 100 seconds unused (`callsClient`), under the server's two minutes. A read waits for what was sent before it, so leaving a screen while a change is on its way cannot show the old value. A change that answers only its refusal is sent through `ApiRequests.sent`, which says why when nothing answered (`prefix.noConnection`) and hands the answer to its caller to read; an `ApiObject`'s go through `ApiObject.change`, which reads the object again after. `ApiRequests.get` keeps each list it reads, and answers from that copy when the network fails; `ProjectSync` fills the copies on opening a project; `Outbox` holds entries waiting for the network (UC-029). Session tells `Connection` whether each request got an answer and the moment of each copy it answered with; `NoConnectionLine`, in the app's frame, shows the line over every screen while there is none (redix-app #93). Session counts every change the API accepted (an answer under 300), but the person's number of rows, which the newest entries follow by the renewal (redix-app #122 R10). A screen coming back from another reads again what it shows only when that count moved while it was away (`ApiRequests.changedWhile`, redix-app #122): Home and Entries. Pull to refresh reads what Home shows at any time.
4. Each screen declares its `path` and its element `Key`s.
5. «إضافة قيد» from the icon's menu or the home-screen widget is one link, `/add-entry`; its route reads the projects, then lands as `AppRoutes._addEntryLanding` says: Add entry in the default project, its home, or the project list (redix-app #86). Add entry sits under its project's home, so a link that opens it has the home behind it.

## Data the API owns

Settings such as projects keep nothing on the phone: the API owns every rule, the app sends the change and draws what the API answers. `ApiList` reads the list again after every answer, so its order and each status have one source. A screen with two lists reads them at once. `Projects` and `Users` extend it, and hold only their own calls; `ApiListBody` draws its states on every such screen; a screen that filters its list hands it `keeps`, so a filter that keeps nothing says so in the list's own empty line. Every refusal becomes a word key in one place, `refusalOf` in `lib/api/api.dart`: the code the API names, or `refused` when it names none. Every answer becomes what the app holds in one place too, `madeFrom` in `lib/api/api.dart`: one in a shape this version no longer reads, as a copy an earlier version kept on the phone may be, fails as nothing kept would (redix-api #126). A change whose answer says more than a code takes it from `ApiObject.changeAnswered`, which returns it. A list whose address follows what is asked, like a search, moves with `ApiList.pointAt`, and an answer from the old address never shows.

A screen reads what it shows when it shows it, and again only after a change the API accepted; what it hides is never read (redix-app #122). An object read only while shown says `readsOnlyWhileShown`, and its load does nothing while nothing listens: the summary, the Entries screen's list, the Notifications screen's list and the projects screen's join requests. A list the screen before has just read is opened with `loadOnOpenOnce`, which reads only when it has not answered since sign-in: Home's projects, the table sheet, Account history's accounts and members, the Notifications screen's projects. Every list read a page at a time follows the person's number of rows through `ApiObject.readAgainOnNumberOfRows`: one a screen shows is read again once when a renewal says another number, kept in Settings, on the web or on another phone.

## Rules every part follows

| Rule | Where it lives |
| --- | --- |
| No word value in the code; words come from the API | `lib/words/` |
| No color in a screen: every color is an `AppColor`, named for what it is for and read from the theme, so a design change or a dark mode is made in one file (the owner, 9 Nov 2026) | `lib/ui/app_color.dart`; `app_color_test` fails on any other file that picks a color |
| No gap as a number in a screen: a `SizedBox` between two things takes its height or width from `AppGap` (tiny 4, small 8, medium 12, large 16, larger 24, largest 32), so a gap changes in one file (redix-api #230, the review of 31 Dec 2026) | `lib/ui/app_gap.dart` |
| Every element a user sees or acts on has a `Key` constant on its screen, and every label, icon, title, subtitle, card and message has one too: a part inside a keyed element takes its element's key and the part's name (`HomeScreen.accountsKey(id).label`), and a message its word (`messageKeyOf('projects.pendingEntries')`). A test finds an element by its key, never by its text or its place | Each screen, `PartKeys`, `messageKeyOf` |
| A button that sends something goes through `ActOnce`: the first tap runs its action and the button stays gray until the action ends, so a double tap cannot act twice; buttons that must not run together share one `ActOnce` (the owner, 10 Nov 2026). `BottomButton` has it built in. A button that only opens a screen needs none, because the new screen covers it from its first frame | `lib/ui/act_once.dart`, `BottomButton` |
| Light and dark grow from one function, `appThemeOf`, from `AppColor.seed`; Appearance in Shared settings keeps `themeMode_state`, 0 light, 1 dark and 2 the phone's (the default), in `LocalConfig`, which tells `RedixApp` so every screen redraws at once, and on the phone's Flutter redraws with the phone (redix-app #87, #97) | `lib/ui/app_theme.dart`, `LocalConfig`, `SharedSettingsScreen` |
| A screen's main action is `BottomButton`: one full-width filled button in the `Scaffold`'s `bottomNavigationBar`, its bar keyed `BottomButton.barKey`, its word alone, or a plus before it when it adds (`BottomButton.add`, redix-app #110 D2); no screen draws a floating button. Adding what is added rarely is `TitleBarAdd`, a plus in the title bar instead (Accounts, Documents, Payment methods, Users: redix-app #101, #106). Without the permission either shows grayed, never hidden | `lib/ui/bottom_button.dart` |
| An icon stays only where no word stands beside it, or where it says what no word beside it says: alone with its tooltip (search, filter, the gear, the bell, +, history), a control's sign (an arrow, a chevron, the drag handle, the bin under a swiped row), a file's kind, a history line's kind. Never before a row's title or beside a button's word, but the + of a bottom button that adds (redix-app #110) | Each screen; `test/settings/shared_settings_test.dart`, `test/home/project_settings_test.dart`, `test/ui/bottom_button_test.dart` |
| A class serves one purpose, and a file holds one: a screen with its own State; a card, row, dialog or button of its own; or the shapes of one API answer (redix-api #148) | Each feature folder |
| Every public class and member has a doc comment | The lint `public_member_api_docs` |
| The environment's config file (`--dart-define-from-file=config/dev.json`, `config/qa.json` or `config/prod.json`, named as the API's environments `Dev`, `QA` and `Prod`) decides the API's address and, through `build.gradle.kts`, the app's id, its name and its link host; the iPhone app takes the same id and name from the Xcode settings `APP_ID_SUFFIX` and `APP_NAME`, which the test builds pass from the same file (findings row 425); none is built in, and without the file the app is `com.techdetails.redix`, REDIX, `redix.test`, the production names (redix-app #95, #118 D2) | `apiBaseUrl`, `config/`, `build.gradle.kts`, `ios/Runner.xcodeproj`, `tool/test_build_config.sh` |

## Platform owners

A platform widget or package is used only through its owner here; a screen never reaches it beside the owner, so an improvement to the owner reaches every screen.

| Need | Platform | REDIX's owner |
| --- | --- | --- |
| A word on screen | `LocalizationsDelegate` | `Words.of(context)` (`lib/words/words.dart`) |
| A message in the bar, with an action | `SnackBar` | `showMessage`, `showRefusalOf` (`lib/ui/messages.dart`) |
| Remove a row, asking in place | `Dismissible` | `SwipeToRemove` (`lib/ui/swipe_to_remove.dart`) |
| A button pressed once while its work runs | `FilledButton` and the rest | `ActOnce` (`lib/ui/act_once.dart`) |
| A screen's main action at the bottom | Material buttons | `BottomButton` (`lib/ui/bottom_button.dart`) |
| Go to a screen, come back | `go_router` | `AppRoutes` (`lib/app_routes.dart`) |
| A choice kept on this phone | `shared_preferences` | `LocalConfig` (`lib/config/local_config.dart`) |
| What installed the app, so the store it updates from | `package_info_plus` | `Store.ofThisPhone` (`lib/config/store.dart`) |
| The signed-in session, secrets | `flutter_secure_storage` | `Session` (`lib/auth/session.dart`); Google's verifier while its page is open, `SignIn` (`lib/auth/sign_in.dart`) |
| Something read from the API | `http` | `ApiObject`, `ApiList` (`lib/api/api_object.dart`, `lib/api/api_list.dart`) |
| A body sent to the API, gzipped over 1 KB | `http`'s `BaseClient`, `dart:io`'s `gzip` | `GzippedClient` (`lib/api/gzipped_client.dart`), which `main` runs the app with |
| Work done while offline | `http` | `Outbox` (`lib/offline/outbox.dart`) |
| Share, save, receive a file | `share_plus`, `file_saver`, `receive_sharing_intent` | `PhoneFiles` (`lib/attachments/phone_files.dart`) |
| The icon's menu, the home-screen widget | `quick_actions`, `home_widget` | `LauncherAddEntry` (`lib/launcher/launcher_add_entry.dart`) |

## Tests

| Kind | Where | Runs |
| --- | --- | --- |
| Widget tests | `test/` | With the API and secure storage replaced by fakes from `app_harness.dart`, on every `flutter test`; a shared part (a widget, list, card or owner more than one screen uses) has widget tests of its own, beside the Patrol case each rule has (the owner, 26 Dec 2026) |
| End-to-end | `patrol_test/` | The real app on an emulator against the real API; each test also takes the user guide's screenshots |
| Coverage | `tool/coverage.ps1` | The share of `lib`'s hand-written lines the tests run, as a report with no floor: the widget tests' alone when someone runs it, and with Patrol's groups in a Patrol run started with `coverage` ticked, once every group passed. Every other Patrol run collects nothing, and every case must pass (the owner, 31 Dec 2026; redix-api's [Tests](https://github.com/MutebAlMughyiri/redix-api/blob/main/docs/ARCHITECTURE.md#tests)) |

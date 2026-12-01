# Health Hub Redesign and Contacts Sidebar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:**
- **Contacts:** a Notes-style sidebar (All, Groups, Tags), tags on
  contacts, and health roles with current/former and "show on Health
  hub".
- **Health hub:** rebuilt into a card row, log tiles, a provider preview
  and a tidy Notes & cases section.

**Architecture:**
- **Build 1 (Tasks 1–4), Contacts:**
  - extends `ContactRelationship` with health roles and three health
    keys;
  - adds pure provider-status functions;
  - joins contacts to the existing note tags through the contact's note
    id;
  - adds a filter model plus a sidebar that copies the `NotesSidebar`
    drawer and docking pattern.
- **Build 2 (Tasks 5–7), Health hub:**
  - a small log registry drives the tiles and the Edit logs sheet;
  - the provider preview reads `contactsStateProvider`;
  - cases get an All cases screen.

**Tech Stack:** Flutter, Riverpod 3, Drift, GoRouter, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-11-30-health-hub-contacts-redesign-design.md`

## Global Constraints

- **Health role categories:** existing `doctor` (relabelled "Family
  doctor" / "家庭医生"), `pharmacy`, and new `dentist`, `specialist`,
  `hospital`, `physio`.
- **One-at-a-time roles:** only `doctor` and `dentist`.
- **Groups:**
  - Family: self, spouse, parent, child, family.
  - Health providers: doctor, dentist, specialist, hospital, pharmacy,
    physio.
  - Insurance: insurer.
  - Friends: friend.
  - Other: other, plus unknown raw categories.
- **Health keys** live inside the contact JSON's `relationship` map:
  - `healthCurrent` (bool; missing means current);
  - `healthStatusSince` (`yyyy-MM-dd`);
  - `showOnHealthHub` (bool; missing means on when current).
- **The health keys are cleared** when the category changes to a
  non-health role.
- **Tags are not added to `Contact` or its codec.** They live on the
  contact's note, through `ITagRepository`.
- **Per device** (`AppSettings`, `settings_controller.dart`):
  - `contactsSidebarHidden`;
  - `contactsShowFormer`;
  - `healthHubLogs` (an ordered list of shown log ids; null means all
    built logs, in registry order).
- **Synced:** the health keys, because they are on the contact.
- **"Mark as former" and "Make current"** use `showUndoableAction`.
  Undo restores every contact the action changed.
- **Deep links:** `/contacts?group=health|family|insurance|friends|other`,
  `?role=<category name>` and `?tag=<name>`.
- **Health hub order:** card row, Logs, Providers, Notes & cases. The
  hub shows the 3 newest cases.
- **Edit logs lists only built logs:** glucose and activity.
- **House rules:**
  - every new screen gets a HelpId and a `HelpButton`;
  - icon buttons use `HmmIconButton`;
  - ARB keys are appended as text, and zh strings use “”;
  - `dart format` runs on files only;
  - nothing is sent to AI.
- **Commit trailer, exactly:**
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`
- **Never stage** `CLAUDE.md` or
  `docs/superpowers/specs/2026-11-23-smart-reminder-design.md`.

## Review Focus

1. **Contacts saved before this build.** A doctor contact with no health
   keys reads as Family doctor, current, and on the hub. A contact JSON
   from a newer build keeps its unknown relationship keys. *(Task 1)*
2. **Make current on a one-at-a-time role with two current holders**
   (it can happen via sync). Both become former and Undo restores both.
   On a multi-holder role, the others are untouched. *(Task 2)*
3. **A tag on a contact whose note id can't be found.** The tag field
   says it couldn't save the tags, and never throws. *(Task 3)*
4. **A deep link with an unknown group, role or tag.** It falls back to
   All contacts. *(Task 4)*
5. **Logs setting naming a log id the build doesn't know** (from a newer
   build). It is ignored. If no known log remains, the hub shows the
   "+ Add a log" tile. *(Task 5)*

---

### Task 1: Health roles and health keys on contacts

**Files:**
- Modify:
  - `lib/features/contacts/domain/entities/contact.dart`: add the 4 enum
    values, and add `healthCurrent`, `healthStatusSince` and
    `showOnHealthHub` to `ContactRelationship` with sentinel `copyWith`;
  - `lib/features/contacts/data/contact_codec.dart`:
    `_relationshipKnownKeys` and its read and write;
  - `lib/features/contacts/presentation/contact_labels.dart`;
  - `lib/features/contacts/presentation/screens/contacts_list_screen.dart`:
    replace `_Group`/`_groupOf` with the new groups;
  - the contact edit screen's relationship picker, which must list the
    new roles;
  - the ARB files.
- Create: `lib/features/contacts/domain/contact_groups.dart`.
- Test:
  - `test/features/contacts/domain/contact_groups_test.dart`;
  - `test/features/contacts/data/contact_codec_health_test.dart`.

**Interfaces:**
- **Produces, in `contact_groups.dart`:**
  - `enum ContactGroup { family, health, insurance, friends, other }`
  - `ContactGroup groupOf(RelationshipCategory c)`
  - `const healthRoles = [RelationshipCategory.doctor, .dentist, .specialist, .hospital, .pharmacy, .physio]`
    (this order is the role order everywhere)
  - `bool isHealthRole(RelationshipCategory c)`
  - `bool isSingleHolderRole(RelationshipCategory c)` (doctor, dentist)
  - `bool isCurrentProvider(Contact c)`: a health role and
    `healthCurrent != false`
  - `bool showsOnHealthHub(Contact c)`: `isCurrentProvider(c) && c.relationship.showOnHealthHub != false`
  - `ContactRelationship withCategory(ContactRelationship r, RelationshipCategory next)`:
    clears the three keys when `next` isn't a health role
- **ARB (en / zh):**
  - change `relationshipDoctor` to "Family doctor" / "家庭医生";
  - add `relationshipDentist` "Dentist" / "牙医",
    `relationshipSpecialist` "Specialist" / "专科医生",
    `relationshipHospital` "Hospital" / "医院",
    `relationshipPhysio` "Physio" / "理疗师";
  - add `contactsGroupFamily` "Family" / "家人",
    `contactsGroupHealth` "Health providers" / "医疗服务",
    `contactsGroupInsurance` "Insurance" / "保险",
    `contactsGroupFriends` "Friends" / "朋友",
    `contactsGroupOther` "Other" / "其他".

  Reuse the existing group label keys where they already match.

- [ ] **Step 1: Write failing tests**
  - **`groupOf`** maps every category per Global Constraints. `insurer`
    is now `ContactGroup.insurance`.
  - **`showsOnHealthHub`:**
    - a doctor with no keys is true;
    - `showOnHealthHub: false` is false;
    - `healthCurrent: false` is false;
    - a friend is false.
  - **`withCategory(doctorWithKeys, friend)`** clears all three keys.
    Doctor to dentist keeps them.
  - **Codec, old contact:**
    `{"relationship":{"category":"doctor"}}` decodes as a current
    provider on the hub with all keys null, and encodes back without
    adding keys.
  - **Codec, round trip:** `healthCurrent: false`,
    `healthStatusSince: 2025-08-31` and `showOnHealthHub: false`
    survive, written as `"healthStatusSince":"2025-08-31"`.
  - **Codec, unknown keys:** `"relationship":{"category":"dentist","x":1}`
    keeps `x` on encode (Review Focus 1).

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/contacts/domain/contact_groups_test.dart test/features/contacts/data/contact_codec_health_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  - Contacts list grouping uses `groupOf`, with the five group labels in
    the table's order.
  - The edit screen's picker shows the new roles. Choosing a category
    goes through `withCategory`.

- [ ] **Step 4: Run them plus `test/features/contacts/` and confirm
  they pass**

- [ ] **Step 5: Format the changed files and commit**

  `feat(contacts): health roles and health status on contacts`

---

### Task 2: Provider status: make current, mark former, show on hub (with the Health card)

**Files:**
- Create: `lib/features/contacts/domain/provider_status.dart`.
- Modify:
  - `lib/features/contacts/states/contacts_state.dart`: add the
    actions;
  - `lib/features/contacts/presentation/screens/contact_detail_screen.dart`:
    add the Health card;
  - `help_registry.dart`: add a contact detail Health entry;
  - the ARB files.
- Test:
  - `test/features/contacts/domain/provider_status_test.dart`;
  - `test/features/contacts/presentation/contact_health_card_test.dart`.

**Interfaces:**
- **Consumes:** from Task 1, the helpers in `contact_groups.dart`.
- **Produces:**
  - `List<Contact> makeCurrent(Contact target, List<Contact> all, DateTime today)`
    returns the changed contacts, target included:
    - for a single-holder role, every *other* current contact of the
      same category becomes `healthCurrent: false`, `showOnHealthHub:
      false` and `healthStatusSince: today`;
    - the target becomes `healthCurrent: true`, `showOnHealthHub: true`
      and `healthStatusSince: today`.
  - `Contact markFormer(Contact c, DateTime today)`
  - `Contact setShowOnHub(Contact c, bool on)`
  - `ContactsState`:
    - `Future<List<Contact>> makeCurrent(String id)`
    - `Future<List<Contact>> markFormer(String id)`
    - `Future<void> setShowOnHub(String id, bool on)`
    - `Future<void> restore(List<Contact> previous)`

    The first two return the contacts as they were before, for Undo.
- **ARB:** `contactHealthTitle` "Health" / "健康", `contactHealthRole`
  "Role" / "角色", `contactHealthStatusCurrent` "Current" / "当前",
  `contactHealthStatusFormer` "Former" / "以前",
  `contactHealthSince(date)` "since {date}" / "自 {date}",
  `contactHealthUntil(date)` "until {date}" / "至 {date}",
  `contactHealthShowOnHub` "Show on Health hub" / "显示在健康主页",
  `contactHealthMarkFormer` "Mark as former" / "标为以前",
  `contactHealthMakeCurrent(role)` "Make current {role}" /
  "设为当前{role}". Add undo messages in the
  done/failed/undone/undoFailed style.

- [ ] **Step 1: Write failing tests**
  - **Single-holder swap:** Dr Li (doctor, current) and Dr Chen (doctor,
    former). `makeCurrent(Chen)` returns two contacts: Chen current and
    on the hub, Li former, off the hub and dated today.
  - **Two current holders (Review Focus 2):** with Li and Wu both
    current doctors, `makeCurrent(Chen)` makes both former.
    `ContactsState.restore(previous)` puts both back.
  - **Multi-holder role:** `makeCurrent` on a former specialist leaves
    another current specialist untouched (it returns one contact).
  - **`markFormer`** sets former, off the hub, dated today.
    `setShowOnHub(false)` writes `false`.
  - **Health card widget:**
    - a current doctor shows "Family doctor", "Current · since …", the
      switch and Mark as former;
    - a former one shows "Make current family doctor";
    - a friend has no Health card;
    - Mark as former shows an Undo snackbar, and Undo calls `restore`.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/contacts/domain/provider_status_test.dart test/features/contacts/presentation/contact_health_card_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  The status date is formatted with `DateFormat.yMMM()`. The
  ContactsState actions save each changed contact through
  `saveContact` and then re-list.

- [ ] **Step 4: Run them plus `test/features/contacts/` and
  `test/core/help/`, and confirm they pass**

- [ ] **Step 5: Format and commit**

  `feat(contacts): make current, mark former and show on Health hub`

---

### Task 3: Tags on contacts

**Files:**
- Modify:
  - `lib/features/contacts/data/i_contact_repository.dart`,
    `lib/core/data/local/local_contact_repository.dart`: add
    `Future<Map<String, int>> noteIdsByContactId()`;
  - `contact_edit_screen.dart`: add a `NoteTagField` section;
  - `contact_detail_screen.dart`: add tag chips;
  - the help entries for edit and detail;
  - the ARB files.
- Create: `lib/features/contacts/states/contact_tags_state.dart`.
- Test:
  - `test/core/data/local/local_contact_repository_note_ids_test.dart`;
  - `test/features/contacts/presentation/contact_tags_test.dart`.

**Interfaces:**
- **Produces:**
  - `final contactTagsProvider = StreamProvider<Map<String, List<NoteTagLabel>>>`
    maps a contact id to its tags. It combines
    `ITagRepository.watchNoteTags()` with `noteIdsByContactId()`, and is
    refreshed when `contactsStateProvider` changes.
  - `Future<void> saveContactTags(WidgetRef ref, String contactId, List<String> names)`:
    - it calls `ITagRepository.setTagsForNote(noteId, names)` (the
      existing name-based call, which bumps the note);
    - it throws `ContactNoteMissing` when the contact has no note yet;
    - the edit screen saves the contact first, then the tags, so a new
      contact has its note.
- **ARB:** `contactTagsTitle` "Tags" / "标签",
  `contactTagsSaveFailed` "Couldn't save the tags" / "无法保存标签".

- [ ] **Step 1: Write failing tests**
  - **Repository:** after saving two contacts, `noteIdsByContactId()`
    maps both ids to their note ids. A deactivated contact is absent.
  - **Edit screen, new contact:** add tag "Co-worker" to a new contact
    and save. The contact is saved, then `setTagsForNote(itsNoteId,
    ['Co-worker'])` is called (with a fake tag repo).
  - **Edit screen, tags only:** editing an existing contact's tags alone
    still saves them.
  - **Detail screen:** shows the tag chips from `contactTagsProvider`.
  - **No note (Review Focus 3):** when `noteIdFor` returns null after
    save, a "Couldn't save the tags" snackbar shows, and nothing throws.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/core/data/local/local_contact_repository_note_ids_test.dart test/features/contacts/presentation/contact_tags_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run them plus `test/features/contacts/` and confirm
  they pass**

- [ ] **Step 5: Format and commit**

  `feat(contacts): tags on contacts, shared with notes`

---

### Task 4: Contacts sidebar: All, Groups, Tags, Show former, deep links

**Files:**
- Create:
  - `lib/features/contacts/domain/contact_filter.dart`;
  - `lib/features/contacts/presentation/widgets/contacts_sidebar.dart`.
- Modify:
  - `contacts_list_screen.dart`: drawer under 1000 pt, docked at ≥
    `kNotesSidebarBreakpoint` with a top-bar hide button, a filter bar,
    and grouping by role under the health filters;
  - `lib/core/settings/app_settings.dart` and `settings_controller.dart`:
    add `contactsSidebarHidden`, `contactsShowFormer` and their
    providers;
  - `lib/core/navigation/contact_routes.dart`: read the `group`, `role`
    and `tag` query parameters;
  - `help_registry.dart`: extend the contacts list help with the
    sidebar;
  - the ARB files.
- Test:
  - `test/features/contacts/domain/contact_filter_test.dart`;
  - `test/features/contacts/presentation/contacts_sidebar_test.dart`.

**Interfaces:**
- **Consumes:** Task 1's `groupOf`/`isCurrentProvider`/`healthRoles` and
  Task 3's `contactTagsProvider`.
- **Produces:**
  - `sealed class ContactFilter` with:
    - `AllContacts`
    - `GroupFilter(ContactGroup)`
    - `RoleFilter(RelationshipCategory)`
    - `TagFilter(String name)`
  - `ContactFilter contactFilterFromQuery(Map<String, String> q)`: an
    unknown value gives `AllContacts`.
  - `bool contactMatches(Contact c, ContactFilter f, {required bool showFormer, required List<String> tags})`:
    with `showFormer` false, a former provider fails the
    `GroupFilter(health)` and `RoleFilter` filters, but still passes
    `AllContacts` and `TagFilter`.
  - `ContactsListScreen({ContactFilter initialFilter = const AllContacts()})`.
  - Keys:
    - `contacts-filter-bar`
    - `contacts-filter-clear`
    - `contacts-sidebar-all`
    - `contacts-sidebar-group-<name>`
    - `contacts-sidebar-role-<name>`
    - `contacts-sidebar-tag-<name>`
    - `contacts-show-former`
    - `contacts-sidebar-toggle`
- **ARB:** `contactsAll` "All contacts" / "全部联系人",
  `contactsGroups` "Groups" / "分组", `contactsTags` "Tags" / "标签",
  `contactsShowFormer` "Show former" / "显示以前的",
  `contactsManageTags` "Manage tags…" / "管理标签…",
  `contactsShowing(name)` "Showing {name}" / "正在显示{name}",
  `contactsClearFilter` "Clear" / "清除". Add help keys.

- [ ] **Step 1: Write failing tests**
  - **`contactFilterFromQuery`:**
    - `{group: health}` gives `GroupFilter(health)`;
    - `{role: dentist}` gives `RoleFilter(dentist)`;
    - `{tag: Co-worker}` gives `TagFilter`;
    - `{group: bogus}` or `{role: nurse}` gives `AllContacts` (Review
      Focus 4).
  - **`contactMatches`:** a former doctor is hidden under
    `GroupFilter(health)` unless `showFormer`, and is always shown under
    `AllContacts` and `TagFilter`.
  - **Phone width:**
    - ☰ opens a drawer listing All, the five groups, the roles that have
      contacts under Health, and the tags;
    - each entry shows a count, and the Health and role counts follow
      Show former;
    - tapping Co-worker filters the list and shows the filter bar, and
      Clear resets it.
  - **Wide (1200 px):** the sidebar is docked, and the toggle hides it
    (the setting is written).
  - **Grouping:** with `GroupFilter(health)` the list is grouped by
    role, in `healthRoles` order.
  - **Route:** `/contacts?group=health` opens with the Health filter
    selected.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/contacts/domain/contact_filter_test.dart test/features/contacts/presentation/contacts_sidebar_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  - Search applies within the filter.
  - "Manage tags…" pushes `/notes/tags`.

- [ ] **Step 4: Run them plus `test/features/contacts/`,
  `test/core/help/` and `test/core/settings/`, and confirm they pass**

- [ ] **Step 5: Format and commit**

  `feat(contacts): sidebar with groups, tags and show former`

---

### Task 5: Health hub logs: registry, tiles, Edit logs

**Files:**
- Create:
  - `lib/features/health/presentation/logs/health_log_registry.dart`;
  - `lib/features/health/presentation/widgets/health_log_tiles.dart`;
  - `lib/features/health/presentation/screens/edit_health_logs_sheet.dart`;
  - `lib/features/activity/states/last_activity.dart`.
- Modify:
  - `AppSettings` and `settings_controller.dart`: add `healthHubLogs`
    (`List<String>?`) and its provider;
  - `health_hub_screen.dart`: replace the Glucose and Activity rows with
    the Logs section;
  - `help_registry.dart`: add `HelpId.healthLogsEdit` and the hub entry;
  - the ARB files.
- Test: `test/features/health/presentation/health_log_tiles_test.dart`.

**Interfaces:**
- **Produces:**
  - `class HealthLogDef { final String id; final IconData icon; final Color color; final String Function(AppLocalizations) title; final String route; final String addRoute; final WidgetBuilder latest; }`
    - `latest` builds a small widget that watches its own provider and
      shows the value, unit and time, or "No entries".
  - `const healthLogIds = ['glucose', 'activity']` and
    `List<HealthLogDef> healthLogDefs()`:
    - glucose: route `/glucose`, add `/glucose/new`, reading
      `lastGlucoseReadingProvider` in `glucoseDisplayUnitProvider`;
    - activity: route `/activity?area=health`, add `/activity/new`,
      reading `lastActivityProvider`.
  - `final lastActivityProvider = FutureProvider.autoDispose<Activity?>`
    gives the latest activity of the last 365 days, using
    `activityRepositoryProvider.activitiesBetween`.
  - `List<String> shownHealthLogs(List<String>? saved)`: null means all
    known ids in registry order; unknown ids are dropped.
  - Keys:
    - `health-log-<id>`
    - `health-log-add-<id>`
    - `health-logs-edit`
    - `health-logs-add-tile`
    - `health-logs-switch-<id>`
- **ARB:** `healthLogsTitle` "Logs" / "记录",
  `healthLogsEdit` "Edit logs" / "编辑记录",
  `healthLogsOnHub` "On the hub" / "显示在主页",
  `healthLogsMore` "More logs" / "更多记录",
  `healthLogsHiddenKeepData` "Hidden logs keep their data." /
  "隐藏的记录会保留数据。", `healthLogsAdd` "Add a log" / "添加记录",
  `healthLogsNoEntries` "No entries" / "暂无记录". Add help keys.

- [ ] **Step 1: Write failing tests**
  - **`shownHealthLogs`:**
    - null gives `['glucose', 'activity']`;
    - `['activity', 'bp']` gives `['activity']` (Review Focus 5);
    - `[]` gives `[]`.
  - **Tiles:**
    - the hub shows a Glucose tile with "6.2 mmol/L" from a faked
      `lastGlucoseReadingProvider`;
    - the Activity tile reads "No entries" when there are none;
    - tapping a tile visits `/glucose`, and tapping its "+" visits
      `/glucose/new`.
  - **Edit logs:**
    - switching Activity off writes `healthHubLogs: ['glucose']` and the
      tile disappears;
    - "+ Add a log" shows only when a log is hidden;
    - reordering by drag writes the new order.
  - **No shown logs:** with `healthHubLogs: []`, only the "+ Add a log"
    tile shows.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/presentation/health_log_tiles_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  Edit logs is a modal sheet with a `ReorderableListView` and adaptive
  switches.

- [ ] **Step 4: Run all health tests and `test/core/help/`, and confirm
  they pass**

- [ ] **Step 5: Format and commit**

  `feat(health): log tiles and Edit logs on the Health hub`

---

### Task 6: Health hub card row, provider preview and layout

**Files:**
- Create: `lib/features/health/presentation/widgets/health_providers_section.dart`.
- Modify:
  - `health_hub_screen.dart`: the compact card row, the section order,
    and Logs beside Providers at ≥ 720 pt wide;
  - the help entry;
  - the ARB files.
- Test: `test/features/health/presentation/health_providers_section_test.dart`.

**Interfaces:**
- **Consumes:** Task 1's `showsOnHealthHub` and `healthRoles`, Task 1's
  role labels, and `contactsStateProvider`.
- **Produces:**
  - `HealthProvidersSection`.
  - Keys:
    - `health-providers-all`
    - `health-provider-<contactId>`
    - `health-provider-call-<contactId>`
    - `health-provider-directions-<contactId>`
    - `health-providers-empty`
    - `health-providers-unavailable`
  - Rows push the existing contact detail route.
  - "All" and a long press push `/contacts?group=health`.
- **ARB:** `healthProvidersTitle` "Providers" / "医疗服务",
  `healthProvidersAll` "All" / "全部",
  `healthProvidersEmpty` "Choose providers in Contacts" /
  "在联系人中选择医疗服务",
  `healthProvidersUnavailable` "Providers are not available in Cloud API mode" /
  "云端 API 模式下无法使用医疗服务",
  `healthProvidersHoldHint` "Press and hold to see all providers" /
  "长按查看全部医疗服务".

- [ ] **Step 1: Write failing tests**
  - **List:** with a current doctor (on the hub), a current dentist with
    `showOnHealthHub: false`, a former doctor and a friend, only the
    doctor shows, labelled "Family doctor" with their phone.
  - **Order:** a current pharmacy (on the hub) is listed after the
    doctor.
  - **Navigation:** tapping a row visits the contact detail route. A
    long press and "All" both visit `/contacts?group=health`.
  - **Empty state:** no providers shows the empty row, whose button
    visits `/contacts?group=health`.
  - **Cloud API mode:** the contacts provider throws
    `ContactsCloudApiUnavailable` and the section reads unavailable.
  - **Hub order:** the card row, Logs, Providers and Notes & cases
    appear top to bottom at phone width.
  - **Wide:** at 1200 px, Logs and Providers are side by side.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/presentation/health_providers_section_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  Call and Directions reuse the contact detail screen's existing launch
  helpers (phone, and the maps split).

- [ ] **Step 4: Run all health and contacts tests, and confirm they
  pass**

- [ ] **Step 5: Format and commit**

  `feat(health): provider preview and new hub layout`

---

### Task 7: Notes & cases tidy-up and the All cases screen; full verification

**Files:**
- Create: `lib/features/health/presentation/screens/health_cases_screen.dart`.
- Modify:
  - `health_cases_section.dart`: "+ New case" header button, Health
    notes row, 3 newest cases, "All cases (N) ›" when N > 3;
  - `health_routes.dart` and `route_names.dart`: add `/health/cases`
    (`RouterNames.healthCases`), declared before `/health/cases/new`
    and `/health/cases/:id`;
  - `help_registry.dart`: add `HelpId.healthCases`;
  - the ARB files.
- Test:
  - `test/features/health/presentation/health_cases_screen_test.dart`;
  - update `health_hub_screen_test.dart`.

**Interfaces:**
- **Consumes:** `healthCasesStateProvider` and `attachedNotesProvider`.
- **Produces:**
  - `HealthCasesScreen`.
  - Keys:
    - `health-hub-new-case` (now the header button)
    - `health-hub-all-cases`
    - `health-cases-search`
    - `health-cases-year-<year|all|none>`
    - `health-cases-new`
- **ARB:** `healthCasesTitle` "Cases" / "事项",
  `healthCasesAll(count)` "All cases ({count})" / "全部事项（{count}）",
  `healthCasesSearch` "Search cases" / "搜索事项",
  `healthCasesAllYears` "All" / "全部",
  `healthCasesNoDate` "No date" / "无日期". Add help keys.

- [ ] **Step 1: Write failing tests**
  - **Hub:**
    - with 5 cases, the 3 newest show and "All cases (5)" visits
      `/health/cases`;
    - with 3 cases there's no "All cases" link;
    - "+ New case" is in the section header and isn't a list row.
  - **All cases screen:**
    - cases are grouped by year, newest first, with undated cases last
      under "No date";
    - the 2025 chip shows only 2025;
    - searching "exam" shows only matching titles;
    - "＋" visits `/health/cases/new`;
    - a row visits `/health/cases/<id>`.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/presentation/health_cases_screen_test.dart test/features/health/presentation/health_hub_screen_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Full suite and analyzer**

  Run: `flutter analyze && flutter test`
  Expected: no issues, and all tests pass.

- [ ] **Step 5: Format and commit**

  `feat(health): tidy Notes & cases and an All cases screen`

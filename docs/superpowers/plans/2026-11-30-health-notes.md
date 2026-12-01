# Health Notes and Cases Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Health notes that belong either to Health in general or to one
health **case** (e.g. "Annual exam 2026"). Cases are managed from the
Health hub and are findable with one "Attached to" filter.

**Architecture:**
- A case is a note in catalog `Hmm.HealthMan.Case`, attached to a new
  Health subsystem anchor (`hmm-subsystem-health`).
- Health notes are ordinary General notes whose `parentNoteId` is the
  anchor or a case.
- The existing domain derivation (`effectiveDomain`), `attachedNotesProvider`
  and the ParentToken search do the grouping, so the query engine is
  unchanged.

**Tech Stack:** Flutter, Riverpod 3, Drift, GoRouter, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-11-30-health-notes-design.md`

## Global Constraints

- **Names:**
  - The user-facing word is **Case** (en) / **事项** (zh).
  - The catalog is `Hmm.HealthMan.Case`.
  - The anchor has key `health`, uuid `hmm-subsystem-health`, and the
    persisted English subject `Health`.
- **Case content:**
  - Stored under the house envelope:
    `{"note":{"content":{"HealthCase":{"date":"2026-03-14"}}}}`.
  - The date is `yyyy-MM-dd`.
  - Unknown keys inside `HealthCase` are kept on save.
  - The case title is the note subject.
- **Modes:** local and cloudStorage only. In Cloud API mode the repository
  provider throws `HealthCasesCloudApiUnavailable`, and the hub section
  reads "unavailable".
- **Deleting a case:**
  - It happens only on the case screen, after a confirmation.
  - First every child note (any catalog) is re-parented to the Health
    anchor, then the case note is deleted with `IHmmNoteRepository.deleteNote`.
  - Notes are never deleted along with their case.
- **Health notes are ordinary notes:** no new editor, and nothing sent to
  any AI.
- **House rules:**
  - Every new screen gets a `HelpId` and entry plus a `HelpButton`.
  - Icon buttons use `HmmIconButton`.
  - ARB keys are appended as text (never re-dumped), and zh strings use
    “” quotes.
  - `dart format` is run on files only, never a directory.
- **Commit trailer, exactly:**
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`
- **Never stage** `CLAUDE.md` or
  `docs/superpowers/specs/2026-11-23-smart-reminder-design.md`.

## Review Focus

1. **A general health note written before any card or case exists.** It
   must still list under Health, not General. The anchor maps to a domain
   only when a HealthMan catalog exists. *Pinned in Task 1.*
2. **Deleting a case that has notes.** Its notes appear under Health
   notes afterwards, none are lost, and the case leaves the hub list.
   *Pinned in Task 1 (repo) and Task 3 (screen).*
3. **Case JSON from a newer build with extra keys, or a malformed body.**
   Extra keys survive an edit. A malformed body makes the case read with
   a null date and keep its title, not crash the hub. *Pinned in Task 1.*
4. **A note attached to a case, opened in the editor.** The strip shows
   "Health › ‹title›", not "None". Saving without touching it keeps the
   parent. *Pinned in Task 4.*
5. **Cloud API mode.** The hub still renders its other rows, and the
   section says unavailable. *Pinned in Task 2.*

---

### Task 1: Health case data layer and the Health anchor

**Files:**
- Create:
  - `lib/features/health/domain/health_case.dart`
  - `lib/features/health/data/health_case_codec.dart`
  - `lib/features/health/data/i_health_case_repository.dart`
  - `lib/core/data/local/local_health_case_repository.dart`
  - `lib/features/health/states/health_cases_state.dart`
- Modify:
  - `lib/core/data/repository_providers.dart`: add
    `healthCaseRepositoryModeProvider` next to
    `healthCardRepositoryModeProvider`.
  - `lib/features/notes/data/subsystem_anchor.dart`: add
    `healthAnchorProvider`, and await it in `subsystemAnchorsProvider`.
- Test:
  - `test/features/health/data/health_case_codec_test.dart`
  - `test/core/data/local/local_health_case_repository_test.dart` (copy
    the in-memory DB setup from `local_health_card_repository_test.dart`)
  - `test/features/notes/data/subsystem_anchor_test.dart` (extend)
  - `test/features/notes/states/health_notes_domain_test.dart` (use the
    setup from `notes_list_excludes_anchors_test.dart`)

**Interfaces:**
- **Produces:**
  - `class HealthCase { final int? id; final String title; final DateTime? date; final Map<String, dynamic> extraFields; HealthCase copyWith({String? title, Object? date = _unset}); }`
    uses the sentinel copyWith used by `DriverLicence`.
  - `const healthCaseCatalogName = 'Hmm.HealthMan.Case';` lives in the
    local repo file.
  - The `HealthCaseCodec` class:
    - `static Map<String, dynamic> toMap(HealthCase c)`;
    - `static HealthCase fromNote({required int id, required String subject, required String? content})`,
      which never throws; a malformed body gives `date: null, extraFields: {}`.
  - `IHealthCaseRepository`:
    - `Future<List<HealthCase>> listCases()`: newest date first, null
      dates last, ties by id descending;
    - `Future<HealthCase?> getCase(int id)`;
    - `Future<HealthCase> createCase(HealthCase c, {required int anchorId})`,
      which sets `parentNoteId: anchorId`;
    - `Future<HealthCase> updateCase(HealthCase c)`;
    - `Future<void> deleteCase(int id, {required int moveNotesTo})`.
  - `class HealthCasesCloudApiUnavailable implements Exception`.
  - `final healthCaseRepositoryModeProvider = Provider<IHealthCaseRepository>`,
    which returns the local repo in local and cloudStorage modes and
    otherwise throws `const HealthCasesCloudApiUnavailable()`.
  - `final healthAnchorProvider = FutureProvider<HmmNote>`:
    - first `getOrCreateCatalog(healthCaseCatalogName, '{}')` via
      `noteCatalogRepositoryProvider`;
    - then `ensureSubsystemAnchor(ref, key: 'health', displayName: 'Health')`.
  - `final healthCasesStateProvider = AsyncNotifierProvider<HealthCasesState, List<HealthCase>>` with:
    - `build()` → `listCases()`;
    - `Future<HealthCase> create(String title, DateTime date)`, which
      reads the anchor id from `healthAnchorProvider.future`;
    - `Future<void> save(HealthCase c)`;
    - `Future<void> delete(int id)`, which moves notes to the anchor.
    - Each mutation re-lists. Each also invalidates `attachedNotesProvider`
      for the anchor and the case.

- [ ] **Step 1: Write failing codec tests**

```dart
test('round-trips date and keeps unknown keys', () {
  final c = HealthCaseCodec.fromNote(id: 7, subject: 'Annual exam 2026',
      content: '{"note":{"content":{"HealthCase":{"date":"2026-03-14","doctor":"Dr Li"}}}}');
  expect(c.title, 'Annual exam 2026');
  expect(c.date, DateTime(2026, 3, 14));
  expect(HealthCaseCodec.toMap(c.copyWith(title: 'X')),
      {'doctor': 'Dr Li', 'date': '2026-03-14'});
});
test('malformed body reads as no date, never throws', () {
  final c = HealthCaseCodec.fromNote(id: 1, subject: 'Knee', content: 'not json');
  expect(c.title, 'Knee');
  expect(c.date, isNull);
});
```

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/data/health_case_codec_test.dart`
  Expected: FAIL (undefined names).

- [ ] **Step 3: Implement `health_case.dart` and `health_case_codec.dart`
  to pass**

- [ ] **Step 4: Write failing repository tests**

  Use a real in-memory DB, as the health card repo test does.
  - `listCases orders newest date first`: create 2025-11-02, 2026-03-14
    and null; the dates come back as `[2026-03-14, 2025-11-02, null]`.
  - `createCase attaches to the anchor`: the note's `parentNoteId ==
    anchorId` and its catalog is `Hmm.HealthMan.Case`.
  - `updateCase keeps unknown keys`: seed the content with
    `"doctor":"Dr Li"`, update the title, and the content still contains
    `doctor`.
  - `deleteCase moves every child to the anchor, then deletes the case`:
    - give the case two General notes and one note of another catalog;
    - after `deleteCase(id, moveNotesTo: anchorId)`, all three have
      `parentNoteId == anchorId`;
    - `getCase(id)` is null and `listCases()` excludes it.

- [ ] **Step 5: Run them and confirm they fail**

  Run: `flutter test test/core/data/local/local_health_case_repository_test.dart`
  Expected: FAIL.

- [ ] **Step 6: Implement the repository and the providers**

  - Build `LocalHealthCaseRepository(IHmmNoteRepository, INoteCatalogRepository)`,
    modelled on `LocalHealthCardRepository`.
  - `listCases` pages through `getNotes(catalogId:)` and sorts in Dart.
  - `deleteCase` pages `getNotes(parentNoteId: id, pageSize: 500)` (no
    catalog filter), calls `setParentNote(child, moveNotesTo)` for each,
    then `deleteNote(id)`.
  - Add the mode provider, `localHealthCaseRepositoryProvider`,
    `healthAnchorProvider` and `HealthCasesState`.

- [ ] **Step 7: Write failing anchor and domain tests**

  - **In `subsystem_anchor_test.dart`:**
    - `healthAnchorProvider` creates uuid `hmm-subsystem-health` with
      subject `Health`, and the `Hmm.HealthMan.Case` catalog exists
      afterwards;
    - calling it twice yields one anchor;
    - `subsystemAnchorsProvider` lists both Automobile and Health.
  - **Domain test (Review Focus 1):** with no health card and no case,
    create a General note whose parent is the Health anchor. In
    `NotesListData`, `effectiveDomain(note) == 'HealthMan'`. A General
    note attached to a case also gives `'HealthMan'`.

- [ ] **Step 8: Run them, confirm they fail, implement, and run again**

  Run: `flutter test test/features/notes/data/subsystem_anchor_test.dart test/features/notes/states/ test/core/data/local/local_health_case_repository_test.dart test/features/health/data/`
  Expected: all PASS.

- [ ] **Step 9: Format the changed files only, and commit**

  `feat(health): health cases stored as notes under a Health anchor`

---

### Task 2: Health hub "Notes & cases" section and the Health notes screen

**Files:**
- Create:
  - `lib/features/health/presentation/screens/health_notes_screen.dart`
  - `lib/features/health/presentation/widgets/health_cases_section.dart`
- Modify:
  - `lib/features/health/presentation/screens/health_hub_screen.dart`:
    add the section after the Activity row, behind a `Divider`.
  - `lib/core/navigation/health_routes.dart` and `route_names.dart`: add
    `/health/notes` (`RouterNames.healthNotes`).
  - `lib/features/notes/presentation/catalog_labels.dart`:
    `subsystemLabel` maps `'Health'` to `l.notesSubsystemHealth`.
  - `lib/core/help/help_registry.dart`:
    - a new `HelpId.healthNotes` with its entry;
    - the `healthHub` entry gains a case/notes entry with icon
      `Icons.folder_outlined`.
  - `lib/l10n/app_en.arb` and `lib/l10n/app_zh.arb`.
- Test:
  - `test/features/health/presentation/health_hub_screen_test.dart`:
    extend `_mount` to override `healthCaseRepositoryModeProvider` and
    `healthAnchorProvider`.
  - `test/features/health/presentation/health_notes_screen_test.dart`.

**Interfaces:**
- **Consumes:** from Task 1, `healthCasesStateProvider`,
  `healthAnchorProvider` and `HealthCasesCloudApiUnavailable`. From notes,
  `attachedNotesProvider(int)` (already General-only) and
  `AttachedNotesSection(parentId:, title:, showAdd:)`.
- **Produces:**
  - `HealthNotesScreen` (no args).
  - Keys:
    - `health-hub-notes` (the Health notes row, whose trailing text is the
      count);
    - `health-hub-new-case`;
    - `health-hub-case-<id>` (one per case row);
    - `health-hub-cases-unavailable`;
    - `health-notes-new`.
  - Case rows push `/health/cases/<id>`. "New case" pushes
    `/health/cases/new`. Task 3 adds those routes; until then the tests
    mount stub routes.
- **ARB keys (en / zh):**
  - `healthNotesTitle` "Health notes" / "健康笔记"
  - `healthNotesSection` "Notes & cases" / "笔记与事项"
  - `healthNotesNew` "New health note" / "新建健康笔记"
  - `healthCaseNew` "New case" / "新建事项"
  - `healthCasesUnavailable` "Cases are not available in Cloud API mode" /
    "云端 API 模式下无法使用事项"
  - `notesSubsystemHealth` "Health" / "健康"
  - Help keys `helpHealthNotes*` and `helpHealthHubCases*`, following
    the `help<Screen><Control>Title/Body` naming.

- [ ] **Step 1: Write failing widget tests**

  - `hub lists cases newest first with their note count`: the fake repo
    returns two cases, and the rows appear in order showing the formatted
    date. Tapping `health-hub-case-2` visits `/health/cases/2`.
  - `Health notes row shows the anchor's General notes count and opens /health/notes`.
  - `New case visits /health/cases/new`.
  - `Cloud API mode: section says unavailable, card/glucose/activity rows
    still render` (Review Focus 5): the repo provider throws
    `HealthCasesCloudApiUnavailable`.
  - `HealthNotesScreen lists anchor notes and New health note pushes
    /notes/new?parent=<anchorId>`.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/presentation/`
  Expected: FAIL.

- [ ] **Step 3: Implement the section, screen, routes, labels, help and
  ARB keys**

  - Run `flutter gen-l10n` (or let `flutter test` regenerate).
  - `HealthNotesScreen` copies `VehicleNotesScreen`'s shape:
    `CommonScreenScaffold`, a `HelpButton(HelpId.healthNotes)`, a
    `FilledButton.icon` that pushes `/notes/new?parent=$anchorId` and
    then invalidates `attachedNotesProvider(anchorId)`, and
    `AttachedNotesSection(parentId: anchorId, showAdd: false)`.

- [ ] **Step 4: Run them, confirm they pass, then run
  `flutter test test/core/help/`**

  This is the help and icon-button guard. Expected: PASS.

- [ ] **Step 5: Format the changed files and commit**

  `feat(health): notes & cases section on the Health hub and a Health notes screen`

---

### Task 3: Case form and case screen

**Files:**
- Create:
  - `lib/features/health/presentation/screens/health_case_screen.dart`
  - `lib/features/health/presentation/screens/health_case_form_screen.dart`
- Modify:
  - `health_routes.dart` and `route_names.dart`:
    - `/health/cases/new` (`RouterNames.healthCaseNew`), which builds the
      form for a new case;
    - `/health/cases/:id` (`RouterNames.healthCase`);
    - its child `edit` (`RouterNames.healthCaseEdit`).
    - Declare `new` before `:id`.
  - `help_registry.dart`: `HelpId.healthCase` and `HelpId.healthCaseEdit`,
    each with an entry.
  - The ARB files.
- Test: `test/features/health/presentation/health_case_screens_test.dart`.

**Interfaces:**
- **Consumes:** Task 1's `healthCasesStateProvider` (create, save,
  delete) and `IHealthCaseRepository.getCase`; Task 2's routes and keys.
- **Produces:**
  - `HealthCaseScreen({required int caseId})`.
  - `HealthCaseFormScreen({int? caseId})`.
  - Keys:
    - `health-case-title`, `health-case-date`;
    - `health-case-edit`, `health-case-delete`;
    - `health-case-new-note`;
    - `health-case-form-title`, `health-case-form-date`,
      `health-case-form-save`;
    - `health-case-delete-confirm`.
- **ARB keys (en / zh):**
  - `healthCaseTitleLabel` "Title" / "标题"
  - `healthCaseDateLabel` "Date" / "日期"
  - `healthCaseNewNote` "New note for this case" / "为此事项新建笔记"
  - `healthCaseEdit` "Edit case" / "编辑事项"
  - `healthCaseDelete` "Delete case" / "删除事项"
  - `healthCaseDeleteBody(count)`:
    - en ICU plural: "Delete this case? {count, plural, =0{It has no notes.} =1{Its note stays, under Health.} other{Its {count} notes stay, under Health.}}"
    - zh: "删除此事项？{count, plural, =0{它没有笔记。} other{它的 {count} 条笔记会保留在“健康”下。}}"
  - `healthCaseTitleRequired` "Enter a title" / "请输入标题"
  - `healthCaseNotFound` "This case no longer exists" / "此事项已不存在"
  - Help keys `helpHealthCase*` and `helpHealthCaseEdit*`.

- [ ] **Step 1: Write failing widget tests**

  - `form: Save with an empty title shows Enter a title and saves nothing`.
  - `form: new case defaults the date to today, saves title+date, pops`:
    the fake repo records `createCase` with `anchorId` equal to the
    overridden anchor's id.
  - `form edit: prefilled, save keeps unknown extraFields`.
  - `case screen shows title, date, its notes; New note pushes
    /notes/new?parent=<caseId>`.
  - `delete: confirm text names the note count; confirming calls
    deleteCase(id, moveNotesTo: anchorId) and returns to the hub; cancel
    does nothing` (Review Focus 2). Use a platform-branched dialog;
    test the Material branch.
  - `missing case (getCase → null) shows This case no longer exists`.

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/health/presentation/health_case_screens_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement the screens, routes, help and ARB keys**

  - Edit and Delete use `HmmIconButton` with localized tooltips.
  - The date picker follows the existing `IdCardDateField` style, or the
    platform-branched picker used elsewhere.

- [ ] **Step 4: Run the task tests and `test/core/help/`, and confirm
  they pass**

- [ ] **Step 5: Format the changed files and commit**

  `feat(health): create, edit and delete health cases; case screen lists its notes`

---

### Task 4: Note editor strip offers Health and its cases

**Files:**
- Create: `lib/features/notes/states/attach_choices_state.dart`
- Modify: `lib/features/notes/presentation/screens/note_editor_screen.dart`
  (the `_SubsystemStrip` class, around lines 1401–1470). Change the items
  source, the labels and the localized strip label.
- ARB keys: `notesAttachToSubsystem` "Attach to subsystem" /
  "关联到子系统".
- Test: `test/features/notes/presentation/note_editor_attach_choices_test.dart`,
  set up like `note_editor_file_test.dart`.

**Interfaces:**
- **Consumes:** `subsystemAnchorsProvider`, and Task 1's
  `healthCasesStateProvider` and `healthAnchorProvider`.
- **Produces:**
  - `typedef AttachChoice = ({int id, String? anchorSubject, String? caseTitle});`.
  - `final attachChoicesProvider = FutureProvider<List<AttachChoice>>`, in
    a fixed order:
    1. the anchors (`anchorSubject` set);
    2. the cases, newest first (`caseTitle` set).
  - Loading or failing cases (e.g. Cloud API mode) yields the anchors
    only.
  - The strip builds the labels itself:
    - an anchor is labelled `subsystemLabel(anchorSubject, l)`;
    - a case is labelled `'${l.notesSubsystemHealth} › $caseTitle'`.

- [ ] **Step 1: Write failing tests**

  - `strip lists None, Automobile, Health, then "Health › Annual exam 2026"`.
  - `a note whose parent is a case shows that case as the value`
    (Review Focus 4).
  - `saving untouched keeps the case parent`: open a note attached to
    case 5, edit its body, save. The stored parent stays 5.
  - `choosing Health re-parents the note to the anchor`.
  - `strip label is localized` (zh shows 关联到子系统).

- [ ] **Step 2: Run them and confirm they fail**

  Run: `flutter test test/features/notes/presentation/note_editor_attach_choices_test.dart`
  Expected: FAIL.

- [ ] **Step 3: Implement**

  The strip's `value` is `parentId` when it is any choice's id, else
  null (unchanged rule).

- [ ] **Step 4: Run the new test plus all notes tests**

  Run: `flutter test test/features/notes/`
  Expected: PASS.

- [ ] **Step 5: Format and commit**

  `feat(notes): attach a note to Health or one of its cases from the editor`

---

### Task 5: Search finds a case's notes; full verification

**Files:**
- Test: `test/features/notes/query/health_case_parent_token_test.dart`.
  Use the existing ParentToken and suggestion tests as the model.
- Modify only if a test fails, recording a ruling.

**Interfaces:**
- **Consumes:** the existing `ParentToken(noteUuid:)`, the
  `note_token_suggestions` parent suggestions, and
  `InMemoryNoteQueryEngine`.

- [ ] **Step 1: Write the tests**

  - `ParentToken for a case returns exactly that case's notes`.
  - `parent suggestions include a case by its title`.
  - `case notes count under the HealthMan domain in countsByDomain`.

- [ ] **Step 2: Run them**

  Run: `flutter test test/features/notes/query/health_case_parent_token_test.dart`
  Expected: PASS, since no engine change is planned. If one fails, fix
  the smallest cause and ledger a ruling.

- [ ] **Step 3: Full suite and analyzer**

  Run: `flutter analyze && flutter test`
  Expected: no analyzer issues, and all tests pass.

- [ ] **Step 4: Commit**

  `test(notes): a health case's notes are found by the Attached to filter`

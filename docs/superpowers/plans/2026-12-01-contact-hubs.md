# Contact "On hubs" Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Replace current/former with a per-contact "On hubs" list. Any
contact can be added to the Health hub, from the contact page or from the
hub's + Add picker.

**Spec:** `docs/superpowers/specs/2026-11-30-health-hub-contacts-redesign-design.md`,
section "Revision 1".

## Global Constraints

- **The JSON key is `hubs`:** a list of hub ids at the top level of the
  contact. It is written only once set (null means never set).
- **Hub ids:** `contactHubIds = ['health']`.
- **Default when `hubs` is missing:** `['health']` when the contact has a
  health role, the relationship's raw `healthCurrent != false`, and its
  raw `showOnHealthHub != false`. Otherwise empty.
- **Removed keys:** `healthCurrent`, `healthStatusSince` and
  `showOnHealthHub` are no longer known relationship keys. The codec keeps
  them as unknown keys.
- **Same house rules and commit trailer** as the redesign plan. Never
  stage `CLAUDE.md` or the smart-reminder spec.

## Review Focus

1. **A contact from the previous test build** with `healthCurrent: false`
   or `showOnHealthHub: false` must not appear on the hub, and those keys
   must survive a save. *(Task 1)*
2. **Switching a hub on for a contact with no `hubs` key** keeps any hubs
   it had by default. *(Task 1)*
3. **The picker lists only contacts not already on the hub.** Adding one
   shows it at once. *(Task 2)*

---

### Task 1: The hubs field, the On hubs card, and removing current/former

**Files:**
- Modify:
  - `contact.dart`: add `List<String>? hubs` to `Contact` with
    copyWith; remove the three relationship health fields;
  - `contact_codec.dart`;
  - `contact_groups.dart`: drop `isCurrentProvider`/`showsOnHealthHub`;
    `withCategory` no longer clears keys;
  - `contacts_state.dart`: drop `makeCurrent`/`markFormer`/
    `setShowOnHub`/`restoreProviders`; add `setOnHub`;
  - `contact_filter.dart`: drop `showFormer`;
  - `contacts_sidebar.dart` and `contacts_list_screen.dart`: drop Show
    former;
  - the contact detail screen.
- Create: `lib/features/contacts/domain/contact_hubs.dart`, and
  `widgets/contact_hubs_card.dart`, which replaces `contact_health_card.dart`.
- Delete:
  - `domain/provider_status.dart`;
  - `widgets/contact_health_card.dart`;
  - their tests.
- Strings and help: the "On hubs" card, and the hub label "Health hub".
- Test:
  - `test/features/contacts/domain/contact_hubs_test.dart`;
  - `test/features/contacts/presentation/contact_hubs_card_test.dart`;
  - update the codec, groups, filter and sidebar tests.

**Interfaces (produces):**
- `const contactHubIds = ['health'];`
- `List<String> effectiveHubs(Contact c)`
- `bool isOnHub(Contact c, String hub)`
- `Contact withHub(Contact c, String hub, bool on)`: writes an explicit
  list starting from `effectiveHubs`.
- `ContactsState.setOnHub(String id, String hub, bool on)`
- `String contactHubLabel(String hub, AppLocalizations l)`
- Keys: `contact-hubs-card`, `contact-hub-<id>`.

- [ ] **Step 1: Write failing tests**
  - **`effectiveHubs`:**
    - a doctor with no keys gives `['health']`;
    - a friend gives `[]`;
    - a doctor whose raw relationship has `healthCurrent: false` gives
      `[]`, and so does one with `showOnHealthHub: false`;
    - an explicit `hubs: []` on a doctor gives `[]`;
    - a friend with `hubs: ['health']` gives `['health']`.
  - **`withHub`:**
    - `withHub(friend, 'health', true).hubs` is `['health']`;
    - `withHub(doctorNoKeys, 'health', false).hubs` is `[]`;
    - switching on a second hub keeps the default one (Review Focus 2;
      tested with a fake second id through the function).
  - **Codec:**
    - `hubs` round-trips;
    - a missing `hubs` isn't written;
    - an old relationship
      `{"category":"doctor","healthCurrent":false,"healthStatusSince":"2025-08-31"}`
      survives encode unchanged (Review Focus 1).
  - **Card widget:**
    - every contact (a friend and a doctor) shows the "On hubs" card with
      a Health hub switch;
    - switching it on for a friend saves `hubs: ['health']`;
    - there is no Make current or Mark as former.
  - **Sidebar:** there is no `contacts-show-former`. Updated counts treat
    the former doctor as a doctor.

- [ ] **Step 2: Run them and confirm they fail.** Then implement, and run
  `flutter test test/features/contacts`. Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(contacts): On hubs replaces current/former`

### Task 2: The Health hub lists contacts on the health hub, with + Add

**Files:**
- Modify: `health_providers_section.dart`.
- Create: `lib/features/health/presentation/widgets/hub_contact_picker.dart`.
- Strings: `healthProvidersAdd` "Add" / "添加",
  `hubPickerTitle` "Add to Health hub" / "添加到健康主页",
  `hubPickerProviders` "Health providers" / "医疗服务",
  `hubPickerOthers` "Other contacts" / "其他联系人",
  `hubPickerEmpty` "Everyone is already on the hub" /
  "所有联系人都已在主页上".
- Test: update `health_providers_section_test.dart`.

**Interfaces:**
- Keys:
  - `health-providers-add`
  - `hub-picker-<contactId>`
  - `health-providers-empty`, which now opens the picker.
- Sort order: health roles in `healthRoles` order, then everyone else by
  display name.

- [ ] **Step 1: Write failing tests**
  - **Hub list:** it shows contacts on the hub. A friend with `hubs:
    ['health']` shows after the providers, labelled by its relationship.
    A doctor with `hubs: []` doesn't show.
  - **+ Add:**
    - it opens the picker, which lists only contacts not on the hub,
      providers first;
    - tapping one adds it, and the hub row appears (Review Focus 3).
  - **Empty row:** it opens the picker.
  - **Navigation:** "All" and long press still visit
    `/contacts?group=health`.

- [ ] **Step 2: Implement.** Then run `flutter analyze && flutter test`.
  Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(health): add any contact to the Health hub`

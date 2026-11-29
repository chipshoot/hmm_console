# Calendar Appointment Events Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Calendar events get a type (General / Appointment). An
appointment carries a place and a contact:
- the event screen opens Maps, Call or Message;
- the reminder notification shows "place · contact";
- the agenda shows the place.

**Architecture:**
- Three new optional keys in the event note's JSON: `kind`, `location`,
  `contact`.
- They are decoded by `CalendarEventCodec` with its existing safety rules.
  Unknown values go to `rawKnownValues` and are written back.
- `EventForm` / `buildEvent` carry them through the editor.
- Small pure helpers (body text, contact resolution, launch URIs) keep the
  widgets thin and testable.

**Tech Stack:**
- Flutter, Riverpod 3, GoRouter.
- `url_launcher` (already a dependency).
- gen-l10n (en/zh).

**Spec:** `docs/superpowers/specs/2026-11-28-appointment-events-design.md`

## Global Constraints

- **Kind values:**
  - `kind` is `"general"` or `"appointment"`.
  - Missing or unknown reads as general.
  - An unknown value is kept as is and written back.
- **Location:** `{ "text": "<free text>" }`.
- **Contact:**
  - `{ "contactId": "<id>"?, "name": "<text>", "phone": "<text>"? }`.
  - `name`/`phone` are a copy taken at pick time.
- **Switching to General:** on save, `location` and `contact` are dropped.
- **Repeating appointments:** one place and one contact for the whole
  series. Changing them is a series-only edit.
- **Linked events** (`linkedInfoOf(e) != null`):
  - no type control;
  - their kind, location and contact are never changed by the editor.
- **Maps:**
  - iOS/macOS: `https://maps.apple.com/?q=<text>`.
  - Others: `geo:0,0?q=<text>`.
- **Notification body:** `"<location> · <contact name>"`, either part omitted
  when empty. An existing `extraFields['reminderBody']` String wins.
- **Out of scope:**
  - notification action buttons;
  - Task type;
  - travel time;
  - map preview / geocoding;
  - cloudApi.
- **House rules:**
  - Icon buttons are `HmmIconButton` with a localized tooltip.
  - New controls get `HelpEntry`s in `lib/core/help/help_registry.dart`.
  - All strings go in `lib/l10n/app_en.arb` and `app_zh.arb`, then run
    `flutter gen-l10n`.
  - Platform widgets branch on `Theme.of(context).platform`: Cupertino on
    iOS/macOS, Material 3 elsewhere.
- **Repo rules:**
  - Never `dart format` a directory; format only the files you touched.
  - Never stage `CLAUDE.md` or `docs/superpowers/specs/2026-11-23-smart-reminder-design.md`.
  - Commit trailer, exactly:
    ```
    Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
    Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN
    ```

## Review Focus

1. **Event saved by a newer build with `kind: "task"`** (or a malformed
   `location`/`contact`) is opened and saved by this build. The unknown
   values come back byte-identical. Test: Task 1 step 1, `unknown kind and
   malformed fields round-trip`.
2. **Linked contact deleted, or not yet synced to this device.** The event
   still shows the copied name and phone. Test: Task 4 step 1,
   `resolveAppointmentContact falls back to the stored copy`.
3. **Phone typed as `(416) 555-0199 ext. 2`, or no phone at all.** `tel:`
   gets the dialable characters only. With no phone, no Call or Message
   buttons. Test: Task 4 step 1, `telUri keeps dialable characters`.
4. **Location with `#`, `&`, commas or Chinese.** The Maps link opens the
   whole text, nothing cut at `#` or `&`. Test: Task 4 step 1, `mapsUri
   encodes the whole text`.
5. **Changing the place of one date of a repeating appointment.** The edit
   is forced to apply to the whole series, not silently dropped. Test:
   Task 2 step 1, `appointment fields are series fields`.

---

### Task 1: Event model + codec

**Files:**
- Create: `lib/features/calendar/domain/appointment.dart`
- Modify: `lib/features/calendar/domain/calendar_event.dart` (class
  `CalendarEvent`: constructor, fields, `copyWith`, `==`, `hashCode`)
- Modify: `lib/features/calendar/data/calendar_event_codec.dart` (`_knownKeys`,
  `decode`, `encode`)
- Test: `test/features/calendar/data/calendar_event_codec_test.dart` (new
  group `appointment`)

**Interfaces:**
- Produces, in `appointment.dart`:
  - `enum EventKind { general, appointment }`
  - `class AppointmentLocation { const AppointmentLocation({required String text, Map<String, Object?> extraFields = const {}}); final String text; final Map<String, Object?> extraFields; }`
    with value `==`/`hashCode` (extras compared as JSON, like `EventOwner`).
  - `class AppointmentContact { const AppointmentContact({this.contactId, required this.name, this.phone, this.extraFields = const {}}); final String? contactId; final String name; final String? phone; final Map<String, Object?> extraFields; }`
    with value `==`/`hashCode`.
- Produces, on `CalendarEvent`:
  - `final EventKind kind` (default `EventKind.general`).
  - `final AppointmentLocation? location`.
  - `final AppointmentContact? contact`.
  - `copyWith({…, EventKind? kind, AppointmentLocation? location, bool clearLocation = false, AppointmentContact? contact, bool clearContact = false})`.

- [ ] **Step 1: Write the failing tests** (group `appointment`)

```dart
test('appointment fields decode and encode', () {
  final json = {..._minimal, 'kind': 'appointment',
    'location': {'text': 'Dr Lee Dental, 123 Main St'},
    'contact': {'contactId': 'c1', 'name': 'Dr Lee', 'phone': '+1 416 555 0199'}};
  final e = CalendarEventCodec.decode('e1', json);
  expect(e.kind, EventKind.appointment);
  expect(e.location, const AppointmentLocation(text: 'Dr Lee Dental, 123 Main St'));
  expect(e.contact, const AppointmentContact(contactId: 'c1', name: 'Dr Lee', phone: '+1 416 555 0199'));
  final out = CalendarEventCodec.encode(e);
  expect(out['kind'], 'appointment');
  expect(out['location'], {'text': 'Dr Lee Dental, 123 Main St'});
  expect(out['contact'], {'contactId': 'c1', 'name': 'Dr Lee', 'phone': '+1 416 555 0199'});
});

test('a general event writes none of the new keys', () {
  final out = CalendarEventCodec.encode(CalendarEventCodec.decode('e1', _minimal));
  expect(out.containsKey('kind'), isFalse);
  expect(out.containsKey('location'), isFalse);
  expect(out.containsKey('contact'), isFalse);
});

test('unknown kind and malformed fields round-trip', () {
  final json = {..._minimal, 'kind': 'task', 'location': 'not a map',
    'contact': {'name': 7}};
  final e = CalendarEventCodec.decode('e1', json);
  expect(e.kind, EventKind.general);
  expect(e.location, isNull);
  expect(e.contact, isNull);
  final out = CalendarEventCodec.encode(e);
  expect(out['kind'], 'task');
  expect(out['location'], 'not a map');
  expect(out['contact'], {'name': 7});
});

test('unknown keys inside location and contact are kept', () {
  final json = {..._minimal, 'kind': 'appointment',
    'location': {'text': 'X', 'lat': 43.6},
    'contact': {'name': 'A', 'role': 'dentist'}};
  final out = CalendarEventCodec.encode(CalendarEventCodec.decode('e1', json));
  expect(out['location'], {'text': 'X', 'lat': 43.6});
  expect(out['contact'], {'name': 'A', 'role': 'dentist'});
});
```

`_minimal` is the smallest readable event map already used in that test
file. If there is none, add one with `title`, `start` (a `FloatingTime`
wire map) and `updatedAt`.

- [ ] **Step 2: Run, expect FAIL** (`EventKind` undefined)

Run: `flutter test test/features/calendar/data/calendar_event_codec_test.dart`

- [ ] **Step 3: Implement**

- **Decode:**
  - `kind` uses the existing `enumOf` (unknown → `raw`, general).
  - `location` needs a Map with a String `text`, else `raw['location']`.
  - `contact` needs a Map with a String `name`; `contactId`/`phone` must be
    String or absent. Otherwise `raw['contact']`.
  - Extras via `_extras(m, {'text'})` and
    `_extras(m, {'contactId','name','phone'})`.
- **Encode:**
  - Write `kind` only when it is `appointment` or `raw` has `kind`, using
    `keep('kind', e.kind.name, e.kind == EventKind.general)`.
  - Write `location`/`contact` only when non-null (extras first, then known
    keys, `phone`/`contactId` omitted when null), or when `raw` has the key
    and the field is null.
- **`CalendarEvent`:** add the three fields to `==` and `hashCode`.

- [ ] **Step 4: Run the codec tests and the whole calendar folder, expect PASS**

Run: `flutter test test/features/calendar`

- [ ] **Step 5: Commit**

`feat(calendar): events carry a kind, location and contact`

---

### Task 2: Form, save, and series rule

**Files:**
- Modify: `lib/features/calendar/states/event_edit_state.dart` (`EventForm`,
  `EventForm.fromEvent`, `copyWith`, `buildEvent`)
- Modify: `lib/features/calendar/presentation/screens/event_edit_screen.dart`
  (`_seriesFieldsChanged`: add one line)
- Test: `test/features/calendar/states/event_form_appointment_test.dart` (new)

**Interfaces:**
- Consumes: Task 1 types and `CalendarEvent.copyWith` flags.
- Produces, on `EventForm`:
  - `final EventKind kind` (default general).
  - `final String locationText` (default `''`).
  - `final String contactName` (default `''`).
  - `final String contactPhone` (default `''`).
  - `final String? contactId`.
  - `copyWith(…, EventKind? kind, String? locationText, String? contactName, String? contactPhone, String? contactId, bool clearContactId = false)`.
  - `bool appointmentChangedFrom(EventForm initial)`: true when kind,
    trimmed location, trimmed name, trimmed phone or contactId differ.

- [ ] **Step 1: Write the failing tests**

```dart
test('fromEvent reads the appointment fields', () {
  final f = EventForm.fromEvent(_appt());   // kind appointment, location 'Clinic', contact c1/Dr Lee/555
  expect(f.kind, EventKind.appointment);
  expect(f.locationText, 'Clinic');
  expect((f.contactId, f.contactName, f.contactPhone), ('c1', 'Dr Lee', '555'));
});

test('new appointment saves trimmed fields; blanks become null', () {
  final e = buildEvent(_form(kind: EventKind.appointment, locationText: '  Clinic ',
      contactName: ' ', contactPhone: ''), now: _now);
  expect(e.kind, EventKind.appointment);
  expect(e.location, const AppointmentLocation(text: 'Clinic'));
  expect(e.contact, isNull);
});

test('phone only keeps an empty name', () {
  final e = buildEvent(_form(kind: EventKind.appointment, contactPhone: '555'), now: _now);
  expect(e.contact, const AppointmentContact(name: '', phone: '555'));
});

test('switching to General drops location and contact', () {
  final base = _appt();
  final initial = EventForm.fromEvent(base);
  final e = buildEvent(initial.copyWith(kind: EventKind.general),
      base: base, initial: initial, now: _now);
  expect(e.kind, EventKind.general);
  expect(e.location, isNull);
  expect(e.contact, isNull);
});

test('editing keeps unknown keys inside location and contact', () {
  final base = _appt(locationExtras: {'lat': 43.6}, contactExtras: {'role': 'x'});
  final initial = EventForm.fromEvent(base);
  final e = buildEvent(initial.copyWith(locationText: 'New place'),
      base: base, initial: initial, now: _now);
  expect(e.location!.extraFields, {'lat': 43.6});
  expect(e.contact!.extraFields, {'role': 'x'});
});

test('a linked event keeps its kind, location and contact', () {
  final base = _linkedBirthday().copyWith(kind: EventKind.appointment,
      location: const AppointmentLocation(text: 'Home'));
  final initial = EventForm.fromEvent(base);
  final e = buildEvent(initial.copyWith(kind: EventKind.general, locationText: ''),
      base: base, initial: initial, now: _now);
  expect(e.kind, EventKind.appointment);
  expect(e.location, const AppointmentLocation(text: 'Home'));
});

test('appointment fields are series fields', () {
  final f = EventForm.fromEvent(_appt());
  expect(f.copyWith(locationText: 'Clinic ').appointmentChangedFrom(f), isFalse);
  expect(f.copyWith(locationText: 'Other').appointmentChangedFrom(f), isTrue);
  expect(f.copyWith(clearContactId: true).appointmentChangedFrom(f), isTrue);
  expect(f.copyWith(kind: EventKind.general).appointmentChangedFrom(f), isTrue);
});
```

Write the small builders `_appt`, `_form`, `_linkedBirthday` and `_now` in
the test file. For the linked event, give it an `EventOwner` the way
`linkedInfoOf` recognises; copy the shape from
`event_edit_screen_test.dart`.

- [ ] **Step 2: Run, expect FAIL**

Run: `flutter test test/features/calendar/states/event_form_appointment_test.dart`

- [ ] **Step 3: Implement**

- **`buildEvent`, appointment:**
  - `location = text.isEmpty ? null : AppointmentLocation(text:, extraFields: base?.location?.extraFields ?? {})`.
  - `contact = name.isEmpty && phone.isEmpty ? null : AppointmentContact(contactId:, name:, phone: phone.isEmpty ? null : phone, extraFields: base?.contact?.extraFields ?? {})`.
- **`buildEvent`, general:** use `clearLocation`/`clearContact`.
- **Linked branch:** unchanged; do not pass the new fields.
- **Editor:** `_seriesFieldsChanged` returns true when
  `f.appointmentChangedFrom(initial)`.

- [ ] **Step 4: Run, expect PASS**

Run: `flutter test test/features/calendar`

- [ ] **Step 5: Commit**

`feat(calendar): the event form saves appointment fields`

---

### Task 3: Editor UI, contact picker, strings, editor help

**Files:**
- Create: `lib/features/calendar/presentation/widgets/appointment_editor.dart`
- Create: `lib/features/calendar/presentation/widgets/appointment_contact_picker.dart`
- Modify: `lib/features/calendar/presentation/screens/event_edit_screen.dart`
  (`_formBody`: type control under the title for non-linked events;
  `AppointmentEditor` after the timing block when kind is appointment)
- Modify: `lib/core/help/help_registry.dart` (`HelpId.calendarEventEdit`
  entries)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`, plus the generated
  `lib/l10n/gen/*`
- Test: `test/features/calendar/presentation/event_edit_appointment_test.dart`
  (new; reuse the pump helper pattern of `event_edit_screen_test.dart`)

**Interfaces:**
- Consumes: Task 2 `EventForm` fields, plus `contactsStateProvider`
  (`AsyncNotifierProvider<ContactsState, List<Contact>>`),
  `Contact.displayName`, `Contact.phones` (`ContactPhone.number`) and
  `Contact.addresses` (`ContactAddress.value`).
- Produces:
  - `class AppointmentEditor extends ConsumerWidget { const AppointmentEditor({required EventForm form, required ValueChanged<EventForm> onChanged}); }`
  - `Future<Contact?> showAppointmentContactPicker(BuildContext context, List<Contact> contacts)`:
    - a searchable list sheet;
    - Cupertino modal popup on iOS/macOS, modal bottom sheet elsewhere;
    - returns null on cancel.

**Behaviour:**
- **Type control:**
  - Widget key `calendar-edit-kind`.
  - Segments General / Appointment:
    - `CupertinoSlidingSegmentedControl` on iOS/macOS;
    - `SegmentedButton<EventKind>` elsewhere.
  - Hidden for linked events.
- **Location:**
  - `TextField`, key `calendar-edit-location`.
  - When the linked contact (by `contactId` in the loaded contacts) has
    addresses: a `TextButton` "Use contact's address" (key
    `calendar-edit-use-contact-address`). It fills the first address
    `value`.
- **Contact:**
  - Name field (key `calendar-edit-contact-name`) and Phone field (key
    `calendar-edit-contact-phone`, `TextInputType.phone`).
  - "Choose from Contacts" (key `calendar-edit-choose-contact`). It fills
    name = `displayName`, phone = first phone number or `''`, and
    `contactId` = `id`.
  - Typing in Name or Phone **clears `contactId`**: the contact becomes a
    typed one.
  - A `HmmIconButton` "Remove contact" (key `calendar-edit-clear-contact`)
    clears all three. It is shown when any of them is set.
  - When contacts are loading, failed, or the list is empty (also in
    cloudApi), the Choose button is hidden. Typing still works.
- **Help entries in `calendarEventEdit`:**
  - `Icons.category_outlined` for kind.
  - `Icons.place_outlined` for location.
  - `Icons.person_outline` for contact.

**Strings (en / zh):**

| Key | en | zh |
|---|---|---|
| `calendarKindGeneral` | General | 一般 |
| `calendarKindAppointment` | Appointment | 预约 |
| `calendarLocationLabel` | Location | 地点 |
| `calendarContactLabel` | Contact | 联系人 |
| `calendarContactNameLabel` | Name | 姓名 |
| `calendarContactPhoneLabel` | Phone | 电话 |
| `calendarChooseContact` | Choose from Contacts | 从联系人中选择 |
| `calendarUseContactAddress` | Use contact's address | 使用联系人地址 |
| `calendarClearContact` | Remove contact | 移除联系人 |
| `calendarSearchContacts` | Search contacts | 搜索联系人 |
| `helpCalendarEventEditKindTitle` | Type | 类型 |
| `helpCalendarEventEditKindBody` | General is a plain reminder. Appointment adds a place and a contact you can open from the event. | “一般”是普通提醒。“预约”可添加地点和联系人，并可从活动中直接打开。 |
| `helpCalendarEventEditLocationTitle` | Location | 地点 |
| `helpCalendarEventEditLocationBody` | Where the appointment is. It opens in Maps from the event and appears in the reminder. | 预约地点。可在活动中用地图打开，并显示在提醒里。 |
| `helpCalendarEventEditContactTitle` | Contact | 联系人 |
| `helpCalendarEventEditContactBody` | Choose someone from Contacts or type a name and phone number. Typing changes it to your own text. | 从联系人中选择，或输入姓名和电话。手动输入后将使用你输入的内容。 |

Edit ARB files with a script that parses and re-dumps the JSON, keeping key
order and appending the new keys. Then run `flutter gen-l10n`.

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('type control shows the appointment rows', (t) async {
  await pumpEditor(t);                       // new event
  expect(find.byKey(const Key('calendar-edit-location')), findsNothing);
  await t.tap(find.text('Appointment')); await t.pumpAndSettle();
  expect(find.byKey(const Key('calendar-edit-location')), findsOneWidget);
  expect(find.byKey(const Key('calendar-edit-contact-name')), findsOneWidget);
});

testWidgets('choosing a contact fills name, phone and links it', (t) async {
  final c = await pumpEditor(t, contacts: [_contact('c1', 'Dr Lee', phone: '555', address: '1 Main St')]);
  await t.tap(find.text('Appointment')); await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('calendar-edit-choose-contact'))); await t.pumpAndSettle();
  await t.tap(find.text('Dr Lee')); await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('calendar-edit-use-contact-address'))); await t.pumpAndSettle();
  await enterTitleAndSave(t, 'Dentist');
  final saved = savedEvent(c);
  expect(saved.contact, const AppointmentContact(contactId: 'c1', name: 'Dr Lee', phone: '555'));
  expect(saved.location, const AppointmentLocation(text: '1 Main St'));
});

testWidgets('typing in the name unlinks the contact', (t) async {
  final c = await pumpEditor(t, contacts: [_contact('c1', 'Dr Lee', phone: '555')]);
  await t.tap(find.text('Appointment')); await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('calendar-edit-choose-contact'))); await t.pumpAndSettle();
  await t.tap(find.text('Dr Lee')); await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('calendar-edit-contact-name')), 'Dr Lee (office)');
  await enterTitleAndSave(t, 'Dentist');
  expect(savedEvent(c).contact!.contactId, isNull);
});

testWidgets('no contacts: no Choose button, typing works', (t) async {
  await pumpEditor(t, contacts: const []);
  await t.tap(find.text('Appointment')); await t.pumpAndSettle();
  expect(find.byKey(const Key('calendar-edit-choose-contact')), findsNothing);
});

testWidgets('linked event has no type control', (t) async {
  await pumpEditor(t, event: _linkedBirthday());
  expect(find.byKey(const Key('calendar-edit-kind')), findsNothing);
});
```

The helpers `pumpEditor`, `enterTitleAndSave` and `savedEvent` follow the
existing editor test's pump/save helpers. `pumpEditor` overrides
`contactsStateProvider` with a notifier returning `contacts`.

- [ ] **Step 2: Run, expect FAIL**

Run: `flutter test test/features/calendar/presentation/event_edit_appointment_test.dart`

- [ ] **Step 3: Implement** the widgets, strings and help entries as described
  above.

- [ ] **Step 4: Run, expect PASS** for calendar, help and the icon-button
  guard

Run: `flutter test test/features/calendar test/core/help`

- [ ] **Step 5: Commit**

`feat(calendar): appointment type, location and contact in the event editor`

---

### Task 4: Event screen rows, launch links, event help

**Files:**
- Create: `lib/features/calendar/presentation/appointment_links.dart`
- Modify: `lib/features/calendar/presentation/screens/event_detail_screen.dart`
  (in the rows block near the notes `ListTile`, ~line 545: add the location
  and contact rows before notes)
- Modify: `lib/core/help/help_registry.dart` (`HelpId.calendarEvent` entries)
- Modify: ARB files + gen
- Test: `test/features/calendar/presentation/appointment_links_test.dart`
  (new), `test/features/calendar/presentation/event_detail_screen_test.dart`
  (new group `appointment`)

**Interfaces:**
- Consumes: Task 1 types, `contactsStateProvider`, and
  `RouterNames.contactDetail` (route `/contacts/:id`).
- Produces, in `appointment_links.dart`:
  - `Uri mapsUri(String text, TargetPlatform platform)`:
    - iOS/macOS: `Uri.https('maps.apple.com', '/', {'q': text})`;
    - else: `Uri.parse('geo:0,0?q=${Uri.encodeComponent(text)}')`.
  - `Uri? telUri(String? phone)`: keeps `0-9 + * #` only; null when that
    leaves nothing.
  - `Uri? smsUri(String? phone)`: same filter, scheme `sms`.
  - `AppointmentContact resolveAppointmentContact(AppointmentContact c, List<Contact>? contacts)`:
    - when `c.contactId` matches a contact: name = `displayName`, phone =
      first phone number, else `c.phone`;
    - otherwise `c` unchanged.
  - `final appointmentLauncherProvider = Provider<Future<bool> Function(Uri)>((ref) => (u) => launchUrl(u, mode: LaunchMode.externalApplication));`
    Tests override it. Never call `canLaunchUrl`.

**Behaviour on the event screen:**
- **Location row** (key `calendar-location`):
  - `Icons.place_outlined`, the text.
  - Tap launches `mapsUri(text, Theme.of(context).platform)`.
- **Contact row** (key `calendar-contact`):
  - `Icons.person_outline`, the resolved name.
  - Trailing `HmmIconButton`s **Call** (key `calendar-contact-call`,
    `Icons.call`) and **Message** (key `calendar-contact-message`,
    `Icons.message_outlined`), shown only when `telUri` is non-null.
  - Tapping the row opens the contact via
    `context.pushNamed(RouterNames.contactDetail.name, pathParameters: {'id': id})`.
    Only when the contact exists.
- **Launch failures:** a launch returning false or throwing shows a
  SnackBar `calendarLaunchFailed`.
- **No location and no contact:** neither row is shown.

**Strings (en / zh):**

| Key | en | zh |
|---|---|---|
| `calendarCall` | Call | 拨打 |
| `calendarMessage` | Message | 发信息 |
| `calendarLaunchFailed` | Couldn't open that on this device | 无法在此设备上打开 |
| `helpCalendarEventPlaceTitle` | Location | 地点 |
| `helpCalendarEventPlaceBody` | Tap the place to open it in Maps. | 点按地点即可在地图中打开。 |
| `helpCalendarEventContactTitle` | Contact | 联系人 |
| `helpCalendarEventContactBody` | Call or message the contact. Tap the name to open their contact card. | 拨打电话或发信息给联系人。点按姓名可打开联系人卡片。 |

Help icons: `Icons.place_outlined` and `Icons.person_outline`.

- [ ] **Step 1: Write the failing tests**

```dart
// appointment_links_test.dart
test('mapsUri encodes the whole text', () {
  const s = 'Unit #4, 1 King & Queen St, 多伦多';
  final ios = mapsUri(s, TargetPlatform.iOS);
  expect(ios.host, 'maps.apple.com');
  expect(ios.queryParameters['q'], s);
  final android = mapsUri(s, TargetPlatform.android);
  expect(android.scheme, 'geo');
  expect(Uri.decodeComponent(android.toString().split('?q=').last), s);
});

test('telUri keeps dialable characters', () {
  expect(telUri('(416) 555-0199 ext. 2').toString(), 'tel:41655501992');
  expect(telUri('+1 416 555 0199').toString(), 'tel:+14165550199');
  expect(telUri(''), isNull);
  expect(telUri(null), isNull);
  expect(telUri('ext.'), isNull);
  expect(smsUri('+1 416').toString(), 'sms:+1416');
});

test('resolveAppointmentContact uses the current contact', () {
  const c = AppointmentContact(contactId: 'c1', name: 'Old', phone: '1');
  final r = resolveAppointmentContact(c, [_contact('c1', 'Dr Lee', phone: '555')]);
  expect((r.name, r.phone), ('Dr Lee', '555'));
});

test('resolveAppointmentContact falls back to the stored copy', () {
  const c = AppointmentContact(contactId: 'gone', name: 'Dr Lee', phone: '555');
  expect(resolveAppointmentContact(c, const []), c);
  expect(resolveAppointmentContact(c, null), c);
});

// event_detail_screen_test.dart, group 'appointment'
testWidgets('location row opens maps; call and message launch', (t) async {
  final launched = <Uri>[];
  await pumpDetail(t, _appt(location: 'Clinic', name: 'Dr Lee', phone: '555'),
      launcher: (u) async { launched.add(u); return true; });
  await t.tap(find.byKey(const Key('calendar-location')));
  await t.tap(find.byKey(const Key('calendar-contact-call')));
  await t.tap(find.byKey(const Key('calendar-contact-message')));
  expect(launched.map((u) => u.scheme), ['geo', 'tel', 'sms']);   // test platform is android
});

testWidgets('no phone: no call or message buttons', (t) async {
  await pumpDetail(t, _appt(name: 'Dr Lee'));
  expect(find.byKey(const Key('calendar-contact-call')), findsNothing);
});

testWidgets('failed launch shows a message', (t) async {
  await pumpDetail(t, _appt(location: 'Clinic'), launcher: (_) async => false);
  await t.tap(find.byKey(const Key('calendar-location'))); await t.pump();
  expect(find.text("Couldn't open that on this device"), findsOneWidget);
});
```

Follow the existing pump helper in `event_detail_screen_test.dart` and add a
`launcher` override (`appointmentLauncherProvider.overrideWithValue`).

- [ ] **Step 2: Run, expect FAIL**

Run: `flutter test test/features/calendar/presentation/appointment_links_test.dart test/features/calendar/presentation/event_detail_screen_test.dart`

- [ ] **Step 3: Implement** as above.

- [ ] **Step 4: Run, expect PASS**

Run: `flutter test test/features/calendar test/core/help`

- [ ] **Step 5: Commit**

`feat(calendar): open an appointment's place, call or message its contact`

---

### Task 5: Notification body and agenda line

**Files:**
- Modify: `lib/features/calendar/domain/appointment.dart` (add the body
  helper)
- Modify: `lib/features/calendar/notifications/reminder_plan.dart`, ~line 144
  (`final body = e.extraFields['reminderBody'];`)
- Modify: `lib/features/calendar/presentation/widgets/agenda_row.dart` (the
  `ListTile`: add `subtitle`)
- Test: `test/features/calendar/notifications/reminder_plan_test.dart`
  (extend), `test/features/calendar/presentation/agenda_row_test.dart` (new)

**Interfaces:**
- Consumes: Task 1 types.
- Produces: `String? appointmentReminderBody(CalendarEvent e)`:
  - null unless `e.kind == EventKind.appointment`;
  - joins the trimmed non-empty `location?.text` and `contact?.name` with
    `' · '`;
  - null when both are empty.

- [ ] **Step 1: Write the failing tests**

```dart
test('appointmentReminderBody', () {
  expect(appointmentReminderBody(_ev(kind: EventKind.appointment, location: 'Clinic', name: 'Dr Lee')), 'Clinic · Dr Lee');
  expect(appointmentReminderBody(_ev(kind: EventKind.appointment, location: 'Clinic')), 'Clinic');
  expect(appointmentReminderBody(_ev(kind: EventKind.appointment, name: 'Dr Lee')), 'Dr Lee');
  expect(appointmentReminderBody(_ev(kind: EventKind.appointment)), isNull);
  expect(appointmentReminderBody(_ev(kind: EventKind.general, location: 'Clinic')), isNull);
});

test('planned appointment reminder carries the body; reminderBody wins', () {
  // existing _plan/_ev helpers in reminder_plan_test.dart
  expect(_plan([_appt('a', location: 'Clinic', name: 'Dr Lee')]).single.body, 'Clinic · Dr Lee');
  expect(_plan([_appt('b', location: 'Clinic', extra: {'reminderBody': 'Bring card'})]).single.body, 'Bring card');
});

testWidgets('agenda row shows an appointment location', (t) async {
  await pumpAgendaRow(t, _appt('a', location: 'Dr Lee Dental, 123 Main St'));
  final text = t.widget<Text>(find.text('Dr Lee Dental, 123 Main St'));
  expect(text.maxLines, 1);
  expect(text.overflow, TextOverflow.ellipsis);
});
```

- [ ] **Step 2: Run, expect FAIL**

Run: `flutter test test/features/calendar/notifications/reminder_plan_test.dart test/features/calendar/presentation/agenda_row_test.dart`

- [ ] **Step 3: Implement**

- `reminder_plan.dart`:
  `final extra = e.extraFields['reminderBody']; final body = extra is String ? extra : appointmentReminderBody(e);`
  then pass `body` as before.
- Agenda subtitle: shown only for appointments with a non-empty location.
  It uses the same muted colour as the title when muted.

- [ ] **Step 4: Run the full suite and the analyzer, expect PASS**

Run: `flutter analyze && flutter test`
Expected: analyzer reports no issues; all tests pass (baseline 4750 + 1
skipped, plus the new ones).

- [ ] **Step 5: Commit**

`feat(calendar): appointment reminders and agenda rows show the place`

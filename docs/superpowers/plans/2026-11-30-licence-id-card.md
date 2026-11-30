# Licence Follows the Health Card — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the driver's licence the same flow as the health card:
- a read view, then Edit;
- tap Front or Back to scan that side;
- the number comes from the barcode, and the dates, class and province from the printed text;
- Renew.

Both cards are built on one shared ID card part.

**Architecture:**
- A new `lib/features/id_card/` holds the shared widgets and helpers: photo thumbnails, the full-screen viewer, the scan slot, form fields, capturing one side, saving photos, and masking.
- The card-text helpers (dates, labels, province) move from the health card parser to `doc_scan/data/ids/card_text.dart`.
- The health card is refactored onto the shared part with no change in behaviour.
- The licence gets readers (a Code 39 barcode reader and a text parser), `applyLicenceScan`, and new read and edit screens.

**Tech Stack:** Flutter, Riverpod 3, GoRouter, ML Kit text recognition and barcode scanning (both already dependencies), and the doc_scan pipeline.

**Spec:** `docs/superpowers/specs/2026-11-30-licence-id-card-design.md`

## Global Constraints

- Licence and health card details are read on the phone only, never by AI. Every licence reader has `ReaderKind.onDevice`, and `DriverLicenceType.aiPolicy` stays `DocAiPolicy.never`.
- The stored licence format (`DriverLicenceCodec`) does not change. Old notes load and save exactly as before, `extraFields` included.
- A scan never clears a field. When renewing, an unread field keeps its old value and is marked "Not read".
- The health card keeps its behaviour, keys and tests. Its test files may only gain tests, except where a task says otherwise.
- `/licence/show` and `LicenceShowScreen(licence:, showBackFirst:)` keep working. The automobile hub and routes depend on them.
- Every icon button is a `HmmIconButton` with a localized tooltip. `driver_licence_screen.dart` leaves the allow-list in `test/core/help/icon_button_guard_test.dart`.
- Every new or rewritten screen has a `HelpId`, an entry in `help_registry.dart` and a `HelpButton`. ARB keys are appended as text, never by re-dumping the JSON, in both `app_en.arb` and `app_zh.arb`. Run `flutter gen-l10n` afterwards.
- Format individual files only, never a directory: `dart format <files>`.
- Each commit message ends with these two lines:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN
  ```
  Never stage `CLAUDE.md` or `docs/superpowers/specs/2026-11-23-smart-reminder-design.md`.

## Review Focus

1. A saved number typed differently (`A1234 56789 01234`, no dashes, lower case) compared with a scanned `A1234-56789-01234`. Renew must treat them as the same number, without counting it as filled or rewriting it. Test in Task 5.
2. The barcode reads but the front text is unreadable (glare). The number fills, and in Renew the dates and class are marked Not read and keep their old values. Test in Task 7.
3. A Code 39 value with `*` start/stop marks, spaces, dashes or lower case still gives `A1234-56789-01234`. Any other value gives no number. Test in Task 4.
4. Back scanned first, then a front whose text holds a different number-like string. The barcode number from the back wins over the text. Test in Task 4 (merge) and Task 7.
5. Saving a licence that has `extraFields` keeps them through `copyWith` and the edit screen. Test in Task 5.

---

### Task 1: Shared card text (dates, labels, province)

**Files:**
- Create: `lib/features/doc_scan/data/ids/card_text.dart`
- Modify: `lib/features/doc_scan/data/ids/health_card_parser.dart` (remove the moved helpers; use the shared ones)
- Test: `test/features/doc_scan/data/ids/card_text_test.dart`. The health card parser tests stay unchanged and must still pass.

**Interfaces:**
- Produces:
  - `final RegExp cardIssuedLabel` (`\b(ISS|D[ÉE]L|ISSUED)\b`, case-insensitive);
  - `final RegExp cardExpiryLabel` (`\b(EXP|EXPIRY|EXPIRES)\b`, case-insensitive);
  - `final RegExp cardBirthLabel` (`\b(DOB|DDN|BIRTH)\b`, case-insensitive);
  - `List<DateTime> allCardDates(String s)`;
  - `({DateTime? issued, DateTime? expiry}) labelledCardDates(List<String> lines)`, which uses the three labels and has the same rules as today's `_labelledDates`, birth label included;
  - `({DateTime? issued, DateTime? expiry}) cardDatesByOrder(String text, {DateTime? issued, DateTime? expiry})`, which only fills the ones passed as null, by the "latest is expiry, issue is the latest earlier date within 10 years" rule;
  - `String? cardProvince(String text)`, using today's `_provinces` map.

- [ ] **Step 1: Write the failing tests** in `card_text_test.dart`:

```dart
test('slash dates beside Ontario licence labels', () {
  final d = labelledCardDates(['4a ISS/DÉL 2020/01/15', '4b EXP 2025/03/12']);
  expect(d.issued, DateTime(2020, 1, 15));
  expect(d.expiry, DateTime(2025, 3, 12));
});
test('slash dates below labels with a birth label in the row', () {
  final d = labelledCardDates([
    '3 DOB/DDN  4a ISS/DÉL  4b EXP',
    '1980/01/02  2020/01/15  2025/03/12',
  ]);
  expect(d.issued, DateTime(2020, 1, 15));
  expect(d.expiry, DateTime(2025, 3, 12));
});
test('by order fills only what is missing', () {
  final d = cardDatesByOrder('1980/01/02 2020/01/15 2025/03/12',
      issued: DateTime(2019, 1, 1));
  expect(d.issued, DateTime(2019, 1, 1));
  expect(d.expiry, DateTime(2025, 3, 12));
});
test('province by name', () {
  expect(cardProvince('ONTARIO DRIVER\'S LICENCE'), 'Ontario');
  expect(cardProvince('nothing'), isNull);
});
test('a 4-3-3 health number is not a date', () {
  expect(allCardDates('1234 567 890'), isEmpty);
});
```

- [ ] **Step 2: Run** `flutter test test/features/doc_scan/data/ids/card_text_test.dart`. Expected: compile FAIL (no `card_text.dart`).
- [ ] **Step 3: Move the helpers.** Move `_month`, `_valid`, `_ymd`, `_date`, `_allDates`, `_labelledDates`, the order fallback and `_provinces` into `card_text.dart` under the names above. `parseHealthCardText` calls them; its behaviour is unchanged.
- [ ] **Step 4: Run** `flutter test test/features/doc_scan/data/ids/`. Expected: all pass, including the unchanged health card parser tests.
- [ ] **Step 5: Commit** `refactor(doc_scan): card dates, labels and province shared by ID cards`.

### Task 2: Shared ID card helpers (mask, capture, photo store)

**Files:**
- Create: `lib/features/id_card/id_card_mask.dart`, `lib/features/id_card/capture_id_card_side.dart`, `lib/features/id_card/id_card_photo_store.dart`
- Modify: `lib/features/health/states/health_card_state.dart` (use the photo store; `maskHealthNumber` is removed and callers use `maskIdNumber`), `lib/features/health/presentation/screens/health_card_screen.dart`, `health_hub_screen.dart`, `health_card_edit_screen.dart` (`_capture` → `captureIdCardSide`)
- Test: `test/features/id_card/id_card_mask_test.dart`

**Interfaces:**
- Produces:
  - `String maskIdNumber(String number)`: every letter or digit except the last 3 letters/digits becomes `•`, and separators (`-`, space) are kept;
  - `Future<PickedImageBytes?> captureIdCardSide(WidgetRef ref)`: the document scanner's first page where the scanner is available, otherwise `imageByteSourceProvider` with the camera; null on cancel;
  - `Future<VaultRef> persistIdCardPhoto(Ref ref, int noteId, PickedImageBytes pick)`: stored with `sensitive: true`;
  - `Future<void> deleteIdCardPhotos(Ref ref, List<VaultRef> removed)`: does nothing for an empty list or in `DataMode.cloudApi`.

- [ ] **Step 1: Write the failing test:**

```dart
expect(maskIdNumber('1234567890'), '•••••••890');
expect(maskIdNumber('A1234-56789-01234'), '•••••-•••••-••234');
expect(maskIdNumber('12'), '12');
```

- [ ] **Step 2: Run** it. Expected: compile FAIL.
- [ ] **Step 3: Implement** the three files, then switch the health card over: `HealthCardState._persist` and `_deleteRemoved` call the photo store, and every `maskHealthNumber` call becomes `maskIdNumber`.
- [ ] **Step 4: Run** `flutter test test/features/id_card test/features/health`. Expected: all pass, with no health test edited.
- [ ] **Step 5: Commit** `refactor(id_card): shared mask, capture and photo store; health card uses them`.

### Task 3: Shared ID card widgets; the health card uses them

**Files:**
- Create:
  - `lib/features/id_card/presentation/id_card_photo_thumbs.dart`
  - `lib/features/id_card/presentation/id_card_show_screen.dart`
  - `lib/features/id_card/presentation/id_card_scan_slot.dart`
  - `lib/features/id_card/presentation/id_card_fields.dart`
- Modify: `health_card_screen.dart`, `health_card_edit_screen.dart`, and `health_card_show_screen.dart`, which becomes a thin wrapper.
- Test: `test/features/id_card/id_card_widgets_test.dart`. The health card screen tests stay unchanged.

**Interfaces** (every widget takes `String keyPrefix`; each key is `'$keyPrefix-…'`, so the health card passes `'health-card'` and keeps its keys):
- `IdCardPhotoThumbs({required String keyPrefix, required String frontLabel, required String backLabel, required String noPhotoLabel, VaultRef? front, VaultRef? back, required void Function(bool front) onOpen})`
  - Keys `'$keyPrefix-view-front'` and `'$keyPrefix-view-back'`.
  - Shows a lock icon when the vault isn't unlocked, otherwise the image.
  - A side with no photo is not tappable.
- `IdCardShowScreen({required String keyPrefix, required String title, required String frontLabel, required String backLabel, required String noPhotoLabel, VaultRef? front, VaultRef? back, bool showBackFirst = false, List<String> lines = const [], HelpId? helpId})`
  - Behaves as `HealthCardShowScreen` does today: black background, `InteractiveViewer` from 1× to 5×, tap to flip when both sides exist, `VaultLockedNotice(onDark: true)` when locked.
  - Keys `'$keyPrefix-show-image'` and `'$keyPrefix-show-side'`.
  - `lines` are drawn under the side label, with the first one in bold.
- `IdCardScanSlot({required String keyPrefix, required bool front, required String label, required String removeTooltip, PickedImageBytes? pending, VaultRef? saved, required bool busy, required VoidCallback onScan, required VoidCallback onRemove})`
  - Keys `'$keyPrefix-photo-front|back'` and `'$keyPrefix-remove-front|back'`.
  - Shows the pending image, or a lock icon when only a saved photo exists, or an add-photo icon when empty.
- `IdCardTextField({required String keyPrefix, required String field, required String label, required TextEditingController controller, bool notRead = false, required String notReadLabel, TextInputType? keyboardType})`
  - Key `'$keyPrefix-field-$field'`.
  - Not-read hint key `'$keyPrefix-not-read-$field'`.
- `IdCardDateField({required String keyPrefix, required String field, required String label, required String notSetLabel, DateTime? value, bool notRead = false, required String notReadLabel, required ValueChanged<DateTime> onChanged})`
  - Uses the same key scheme as `IdCardTextField`.

- [ ] **Step 1: Write the failing widget tests** (`keyPrefix: 'x'`):
  - `IdCardScanSlot`: tapping `x-photo-front` calls `onScan`; tapping `x-remove-front` calls `onRemove`; with no pending or saved photo there is no remove button.
  - `IdCardShowScreen` with both sides and `showBackFirst: true` shows `backLabel`; tapping `x-show-image` shows `frontLabel`; `lines: ['N1', 'Expires Y']` shows both.
  - `IdCardPhotoThumbs` with only a front: tapping `x-view-back` does not call `onOpen`.
- [ ] **Step 2: Run** `flutter test test/features/id_card/id_card_widgets_test.dart`. Expected: compile FAIL.
- [ ] **Step 3: Implement** the widgets by lifting today's health card code:
  - `_photo` → thumbs;
  - `HealthCardShowScreen` → show screen;
  - `_slot` → scan slot;
  - `_field` and `_dateRow` → fields.

  Then rebuild the three health screens on them with `keyPrefix: 'health-card'`. `HealthCardShowScreen(card:, showBackFirst:)` stays as a wrapper passing `lines: [number + version, l.healthCardExpires(date)]` and `helpId: HelpId.healthCardShow`.
- [ ] **Step 4: Run** `flutter test test/features/id_card test/features/health`. Expected: all pass, with no health test edited.
- [ ] **Step 5: Commit** `refactor(id_card): shared photo, viewer, slot and field widgets; health card uses them`.

### Task 4: Licence readers (barcode number, front text)

**Files:**
- Create: `lib/features/doc_scan/data/ids/licence_parser.dart`, `lib/features/doc_scan/data/ids/licence_barcode_scanner.dart`
- Modify: `lib/features/doc_scan/domain/ids/driver_licence_type.dart`, `lib/features/doc_scan/providers/doc_scan_providers.dart`
- Test: `test/features/doc_scan/data/ids/licence_parser_test.dart`, `test/features/doc_scan/domain/driver_licence_type_test.dart`

**Interfaces:**
- `LicenceDraft({String? number, String? licenceClass, String? jurisdiction, DateTime? issuedDate, DateTime? expiryDate, String? rawText, DraftSource draftSource = DraftSource.onDeviceParser})`
  - `isEmpty` is true when all five fields are null.
  - Keep the const no-arg form.
- `String? licenceNumberFromBarcode(String raw)`:
  - remove `*`, spaces and `-`, then upper-case;
  - when the result matches `^[A-Z]\d{14}$`, return `A1234-56789-01234` form (1 + 4, 5, 5);
  - otherwise return null.
- `LicenceDraft? parseLicenceText(List<String> lines)`:
  - number: the first match of `(?<![A-Z0-9])([A-Z])\s*(\d{4})\s*-?\s*(\d{5})\s*-?\s*(\d{5})(?!\d)`, formatted as above;
  - dates: `labelledCardDates`, then `cardDatesByOrder`;
  - jurisdiction: `cardProvince`;
  - class: the first token after `\b(CLASS|CAT[ÉE]GORIE)\b` on the same line, or the next line's first token, matching `^[A-GM](?:Z|[12])?$`;
  - returns null when nothing was read.
- `abstract interface class LicenceBarcodeScanner { Future<String?> scan(ScanInput input); }`
  - `MlKitLicenceBarcodeScanner` (const) is modelled on `MlKitContactCodeScanner`, with formats `code39, code128, code93, pdf417`.
  - It returns the first raw value that `licenceNumberFromBarcode` accepts. It returns null for a PDF.
- Readers (both `ReaderKind.onDevice`):
  - `LicenceBarcodeReader(LicenceBarcodeScanner)` gives `LicenceDraft(number:, draftSource: DraftSource.machineReadable)`;
  - `LicenceTextReader` gives `parseLicenceText(ocr lines)`.
- `const DriverLicenceType([LicenceBarcodeScanner barcodes = const MlKitLicenceBarcodeScanner()])`:
  - `readers` returns `[LicenceBarcodeReader(barcodes), const LicenceTextReader()]`;
  - `merge` is field by field, primary first;
  - `check` always passes;
  - `id`, `pagePlan`, `sensitiveImages` and `aiPolicy` are unchanged.
- `final driverLicenceTypeProvider = Provider<DriverLicenceType>((_) => const DriverLicenceType());`

- [ ] **Step 1: Write the failing tests:**

```dart
// licence_parser_test.dart
test('barcode value to the printed number', () {
  expect(licenceNumberFromBarcode('A12345678901234'), 'A1234-56789-01234');
  expect(licenceNumberFromBarcode('*a1234-56789 01234*'), 'A1234-56789-01234');
  expect(licenceNumberFromBarcode('123456789012345'), isNull);
  expect(licenceNumberFromBarcode('A1234567890123'), isNull); // 13 digits
});
test('front text: number, class, dates, province', () {
  final d = parseLicenceText([
    'ONTARIO', 'DRIVER\'S LICENCE',
    '4d NUMBER A1234-56789-01234',
    '3 DOB/DDN 1980/01/02',
    '4a ISS/DÉL 2020/01/15', '4b EXP 2025/03/12',
    '9 CLASS/CATÉGORIE G',
  ])!;
  expect(d.number, 'A1234-56789-01234');
  expect(d.licenceClass, 'G');
  expect(d.issuedDate, DateTime(2020, 1, 15));
  expect(d.expiryDate, DateTime(2025, 3, 12));
  expect(d.jurisdiction, 'Ontario');
});
test('class on the line below its label', () {
  expect(parseLicenceText(['CLASS/CATÉGORIE', 'G2'])!.licenceClass, 'G2');
});
test('unrelated text gives nothing', () {
  expect(parseLicenceText(['hello world']), isNull);
});

// driver_licence_type_test.dart
test('every reader is on-device and AI is never allowed', () { ... kinds all onDevice; aiPolicy never });
test('merge: the barcode number wins over the text', () {
  const t = DriverLicenceType();
  final m = t.merge(
    const LicenceDraft(number: 'A1111-11111-11111'),
    const LicenceDraft(number: 'B2222-22222-22222', licenceClass: 'G'),
  );
  expect(m.number, 'A1111-11111-11111');
  expect(m.licenceClass, 'G');
});
```

- [ ] **Step 2: Run** both files. Expected: compile FAIL.
- [ ] **Step 3: Implement** as in the Interfaces block.
- [ ] **Step 4: Run** `flutter test test/features/doc_scan`. Expected: all pass, including `page_plan_test`, `id_ai_guard_test` and `licence_scan_mapping_test`.
- [ ] **Step 5: Commit** `feat(licence): read the number from the barcode and dates/class/province from the front`.

### Task 5: `DriverLicence.copyWith` and `applyLicenceScan`

**Files:**
- Modify: `lib/features/driver_licence/domain/driver_licence.dart` (replace the "no copyWith" note with a sentinel `copyWith`, in the same pattern as `HealthCard.copyWith`)
- Create: `lib/features/driver_licence/domain/apply_licence_scan.dart`
- Test: `test/features/driver_licence/apply_licence_scan_test.dart`

**Interfaces:**
- `DriverLicence copyWith({Object? number, licenceClass, jurisdiction, issuedDate, expiryDate, frontImage, backImage})`:
  - passing `null` clears a field;
  - leaving a parameter out keeps the field;
  - `extraFields` are always kept.
- `({DriverLicence licence, Set<String> notRead, int filled}) applyLicenceScan({required DriverLicence current, required LicenceDraft draft, required bool renew})`
  - Same rules as `applyHealthCardScan`, over the fields `number`, `licenceClass`, `issuedDate`, `expiryDate`.
  - `jurisdiction` is filled only when empty.
  - **Numbers compare normalised:** strip spaces and `-`, then upper-case. An equal number is neither counted nor rewritten.

- [ ] **Step 1: Write the failing tests:**
  - `copyWith(number: null)` clears the number and keeps `extraFields: {'k': 1}`.
  - Add mode fills only empty fields: current `licenceClass: 'G'` with draft `licenceClass: 'G2'` stays `G`.
  - Renew replaces dates and class. A draft with no expiry keeps the old expiry, and `notRead` contains `expiryDate`.
  - Renew with current number `a1234 56789 01234` and draft `A1234-56789-01234` leaves the number unchanged and adds nothing to `filled` for it.
  - Province is filled only when empty, in both modes.
- [ ] **Step 2: Run** `flutter test test/features/driver_licence/apply_licence_scan_test.dart`. Expected: compile FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/features/driver_licence`. Expected: all pass (the codec and roundtrip tests are unchanged).
- [ ] **Step 5: Commit** `feat(licence): copyWith and applyLicenceScan (renew keeps unread fields)`.

### Task 6: Licence read view; the show screen on the shared viewer

**Files:**
- Modify:
  - `lib/features/driver_licence/presentation/screens/driver_licence_screen.dart`: rewrite it as the read view;
  - `licence_show_screen.dart`: make it a wrapper over `IdCardShowScreen` with `keyPrefix: 'licence'`, the same constructor, and lines = the full number, then `'${l.licenceExpires}: yyyy-MM-dd'`;
  - `lib/features/driver_licence/states/driver_licence_state.dart`: use the photo store and `copyWith`;
  - `lib/core/help/help_registry.dart` and the ARB files;
  - `test/core/help/icon_button_guard_test.dart`: remove `driver_licence_screen.dart` from the allow-list.
- Test: rewrite `test/features/driver_licence/driver_licence_screen_test.dart` for the read view. Move `licence_show_screen_test.dart` and `licence_show_zoom_test.dart` to the new keys; they must keep every behaviour they test.

**Interfaces:**
- `DriverLicenceScreen` (the `/licence` route; same class name).
- Keys:
  - `licence-add`, `licence-renew`, `licence-edit`, `licence-number`, `licence-copy-number`, `licence-expiry`, `licence-load-failed`;
  - thumbs `licence-view-front` and `licence-view-back`.
- Renew pushes `/licence/edit?renew=1`; Edit and Add push `/licence/edit` (the route is added in Task 7).
- A tapped photo runs `ensureVaultUnlocked`, then opens `LicenceShowScreen(licence:, showBackFirst: !front)`.
- Help IDs: `HelpId.licence` and `HelpId.licenceShow`.
- New ARB keys, en and zh:
  - `licenceRenew` "Renew"
  - `licenceCopyNumber` "Copy number"
  - `licenceNumberCopied` "Number copied"
  - `licenceExpired` "Expired"
  - `licenceProvince` "Province"
  - `licenceLoadFailed` "Couldn't load your licence"
  - `helpLicenceTitle` "Driver's licence"
  - `helpLicenceSummary` "Your licence: number, class, dates and photos. Photos are protected and open with Face ID, fingerprint or your PIN. The expiry date is on your calendar with a reminder."
  - `helpLicenceRenewTitle` / `helpLicenceRenewBody` "Tap Front, then Back, to scan your new licence. Its number, class, dates and photos replace the old ones; anything the scan couldn't read is marked for you to check."
  - `helpLicenceCopyTitle` / `helpLicenceCopyBody` "Copies the full licence number."
  - `helpLicencePhotosTitle` / `helpLicencePhotosBody` "Tap the front or back photo to see it full screen."
  - `helpLicenceShowTitle` "Licence photo"
  - `helpLicenceShowSummary` "Your licence full screen, for reading the small print or showing it."
  - `helpLicenceShowZoomTitle` / `Body` "Pinch to enlarge the photo; drag to move around it."
  - `helpLicenceShowFlipTitle` / `Body` "Tap the photo to switch between the front and the back, when both are saved."

- [ ] **Step 1: Write the failing tests** (mount through `driverLicenceRoutes` the way `health_card_screens_test.dart` mounts `healthRoutes`, with fakes for the repository, vault, scanner and pipeline):
  - With no licence, the screen shows `licence-add`.
  - While loading, it shows a spinner and not `licence-add`.
  - On a load error, it shows `licence-load-failed` and not `licence-add`.
  - The number shows as `•••••-•••••-••234`, and Copy copies `A1234-56789-01234`.
  - A past expiry shows "Expired".
  - A locked vault with photos shows `VaultLockedNotice` with `licenceUnlockButton`.
  - Tapping `licence-view-back` opens `LicenceShowScreen` on the back.
- [ ] **Step 2: Run** `flutter test test/features/driver_licence`. Expected: FAIL (old screen).
- [ ] **Step 3: Implement** the read view with the shared thumbs, rows built like the health card screen, the state refactor, help and the ARB keys. Then run `flutter gen-l10n`.
- [ ] **Step 4: Run** `flutter test test/features/driver_licence test/core/help test/features/automobile_records`. Expected: all pass.
- [ ] **Step 5: Commit** `feat(licence): read view like the health card; show screen on the shared viewer`.

### Task 7: Licence edit and renew; the DEV probe goes

**Files:**
- Create: `lib/features/driver_licence/presentation/screens/driver_licence_edit_screen.dart`
- Modify:
  - `lib/core/navigation/driver_licence_routes.dart`: add the child `edit`, name `RouterNames.driverLicenceEdit`, which reads `renew=1`;
  - `lib/core/navigation/route_names.dart`;
  - `help_registry.dart` and the ARB files.
- Delete: `lib/features/driver_licence/dev/id_probe_screen.dart`, with its entry gone along with the old screen.
- Test: `test/features/driver_licence/driver_licence_edit_screen_test.dart`; `driver_licence_routes_test.dart` gains `/licence/edit` and `?renew=1`.

**Interfaces:**
- `DriverLicenceEditScreen({bool renew = false})` mirrors `HealthCardEditScreen`:
  - fields: number, class, province (seeded `Ontario` when empty), issued, expiry;
  - per-side `_scanSide(front:)` through `captureIdCardSide`, the pipeline with `ref.read(driverLicenceTypeProvider)` and `sensitive: true`, a session merge, and `applyLicenceScan`;
  - remove buttons and the unchanged-expiry warning;
  - Renew drops the old back when only the front is rescanned;
  - Save runs `ensureVaultUnlocked` when there are new photos, shows a save-failed snackbar on error, and otherwise shows `licenceSaved` and pops;
  - keys use the `licence` prefix (`licence-photo-front`, `licence-field-number`, `licence-not-read-expiryDate`, `licence-save`, `licence-expiry-unchanged-warning`).
- `HelpId.licenceEdit`.
- New ARB keys, en and zh:
  - `licenceScanFilled` "Filled {count} fields from the licence"
  - `licenceScanMatches` "Read the licence. The form already matches."
  - `licenceScanNothing` "Couldn't read the licence"
  - `licenceNotRead` "Not read — check this"
  - `licenceNotSet` "Not set"
  - `licenceExpiryUnchanged` "The expiry date is the same as the old licence's. Check it."
  - `licenceSaveFailed` "Couldn't save the licence"
  - `licenceRemovePhoto` "Remove photo"
  - `helpLicenceEditTitle` "Edit licence"
  - `helpLicenceEditSummary` "Type or scan your licence's details and photos."
  - `helpLicenceEditScanTitle` / `Body` "Tap Front to scan the front, then Back for the back. The back's barcode gives the number; the front gives the dates, class and province. Read on this device only, never by AI."
  - `helpLicenceEditPhotosTitle` / `Body` "Photos are stored protected. The bin button removes a side's photo."

- [ ] **Step 1: Write the failing tests** (fakes as in Task 6; a `_Pipeline` that returns a draft per call):
  - Adding: tapping `licence-photo-back` with a draft holding only the number fills `licence-field-number` and shows "Filled 1 fields from the licence".
  - **Back first, then a front whose draft has another number and the dates:** the number stays the barcode's, and the dates fill.
  - Renew, where the front reads no dates: the old expiry is kept and `licence-not-read-expiryDate` shows.
  - Renew with the same expiry shows `licence-expiry-unchanged-warning`.
  - Removing the front, then Save, deletes its vault file.
  - A failed save shows "Couldn't save the licence".
  - A scan that throws shows "Couldn't read the licence".
  - Routes: `/licence/edit` builds the edit screen, and `?renew=1` sets `renew`.
- [ ] **Step 2: Run** `flutter test test/features/driver_licence`. Expected: FAIL.
- [ ] **Step 3: Implement**, run `flutter gen-l10n`, and delete the probe file.
- [ ] **Step 4: Run** `flutter analyze` (expect no issues) and `flutter test` (expect all tests to pass).
- [ ] **Step 5: Commit** `feat(licence): edit and renew by scanning each side; remove the DEV probe`.

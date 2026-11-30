# Health Hub + Health Card + Face ID Unlock Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Health hub with the health card (details, protected photos,
on-device scan, expiry reminder, renew). Protected photos unlock with Face
ID / fingerprint first and the vault PIN only when that fails.

**Architecture:** The health card mirrors the driver's licence:
- one note in its own catalog;
- a codec that keeps unknown keys;
- a local repository behind a mode provider;
- a dated source for the calendar.

Scanning adds a `healthCard` doc_scan type (sensitive, AI never) with an
Ontario-first parser. The Face ID fix is the iOS usage string plus
`biometricOnly`.

**Tech Stack:** Flutter, Riverpod, Drift notes, local_auth, VisionKit
document scanner (iOS) / image_picker (Android), google_mlkit_text_recognition.

**Spec:** `docs/superpowers/specs/2026-11-30-health-hub-card-design.md`

## Global Constraints

- **Card:**
  - One card per workspace.
  - Catalog `Hmm.HealthMan.HealthCard`.
  - Photos are sensitive vault refs (encrypted), like the licence.
- **Reading:**
  - The card is read on the phone only: doc_scan type `healthCard`,
    `sensitiveImages: true`, AI policy never.
  - It is never sent to an AI.
- **Renew:**
  - The scan replaces version code, issued, expiry, number (if
    different) and photos.
  - Unread fields keep the old value, marked "Not read from the card,
    check this". Values are never cleared.
  - Save warns if the expiry is still the old card's date.
  - The old photos are deleted from the vault after the write succeeds.
- **Calendar:**
  - Expiry gets linked kind `healthCardExpiry`, subsystem `healthCard`,
    key `healthCard:expiry`.
  - Default reminder 30 days before.
  - The user's reminder changes are kept when the date moves.
- **Face ID:**
  - Add `NSFaceIDUsageDescription` = "Hmm uses Face ID to unlock your
    protected photos, such as your driver's licence and health card."
  - `biometricOnly: true`; a failure falls back to the app's vault PIN
    dialog, never the device passcode.
- **Dashboard:** a Health tile (route `health`) is added. The Glucose and
  Activity tiles stay.
- **Cloud API mode:** the card section shows as unavailable, like the
  licence.
- **House rules:**
  - Help entries for hub, card screen and edit screen.
  - en + zh strings; append ARB keys as text.
  - `HmmIconButton`; Cupertino on iOS, Material elsewhere.
  - Never `dart format` a directory.
- **Commits:** every commit message ends with:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`

## Review Focus

1. **A number printed with spaces or dashes, and a version code on the
   same line** (`1234 567 890 AB`). The number is stored as 10 digits and
   the version code as `AB`. Test in Task 4.
2. **Renew where the scan misses the expiry.** The old expiry stays,
   marked "not read". Save shows the warning, and the calendar entry is
   not deleted. Test in Task 5.
3. **A failed or cancelled Face ID.** The PIN dialog appears (no device
   passcode, no dead end). Test in Task 1.
4. **The vault locked when the card screen opens.** It shows the locked
   notice with Unlock, never a broken image. Test in Task 5.
5. **Cloud API mode.** The hub's card row says unavailable and doesn't
   crash on the throwing repository. Test in Task 6.

---

### Task 1: Face ID / fingerprint first, then PIN

**Files:**
- Modify: `ios/Runner/Info.plist` (add the key and string above)
- Modify: `lib/core/data/vault/biometric_gate.dart`
- Modify: ARBs (append `vaultBiometricReason`: en "Unlock your protected photos" / zh "解锁受保护的照片")
- Test: `test/core/data/vault/biometric_gate_test.dart`, `test/core/data/vault/ios_face_id_plist_test.dart`

**Interfaces:**
- Produces: `LocalAuthBiometricGate([LocalAuthentication? auth, String reason = 'Unlock your protected photos'])`.
  - It calls `authenticate(localizedReason: reason, options: AuthenticationOptions(stickyAuth: true, biometricOnly: true))`.
  - `biometricGateProvider` passes the localized reason (read through the
    app locale, or the English default when none).

- [ ] **Step 1: Write failing tests**
  - Gate: with a fake `LocalAuthentication` subclass that records the
    options, `authenticate()` sends `biometricOnly == true` and the reason.
  - A throw resolves to `false` (Review Focus 3: the caller then shows the
    PIN dialog; keep the existing `ensure_vault_unlocked` test that
    biometric false → passphrase dialog).
  - Plist: `File('ios/Runner/Info.plist')` contains
    `<key>NSFaceIDUsageDescription</key>`, followed by the exact string.
- [ ] **Step 2: Run, expect FAIL.**
  `flutter test test/core/data/vault/biometric_gate_test.dart test/core/data/vault/ios_face_id_plist_test.dart`
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run, expect PASS**, plus `flutter test test/core/data/vault test/core/data/attachments`.
- [ ] **Step 5: Commit** — `fix(vault): unlock protected photos with Face ID or fingerprint, then the PIN`

### Task 2: Health card model and storage

**Files:**
- Create: `lib/features/health/domain/health_card.dart`
- Create: `lib/features/health/data/health_card_codec.dart`
- Create: `lib/features/health/data/i_health_card_repository.dart`
- Create: `lib/core/data/local/local_health_card_repository.dart`
- Modify: `lib/core/data/repository_providers.dart` (`healthCardRepositoryModeProvider`)
- Test: `test/features/health/data/health_card_codec_test.dart`, `test/core/data/local/local_health_card_repository_test.dart`

**Interfaces:**
- Produces:
  - `class HealthCard { String? province; String? number; String? versionCode; DateTime? issuedDate; DateTime? expiryDate; VaultRef? frontImage; VaultRef? backImage; Map<String,dynamic> extraFields; HealthCard copyWith({...}) }`
    - Sentinel `copyWith` for the nullable fields, like `DriverLicence`.
  - `const healthCardCatalogName = 'Hmm.HealthMan.HealthCard'`.
  - `abstract interface class IHealthCardRepository { Future<HealthCard?> getCard(); Future<HealthCard> saveCard(HealthCard c); Future<int?> noteId(); Future<String?> noteUuid(); }`
  - `healthCardRepositoryModeProvider`: local repo in local/cloudStorage;
    throws `HealthCardCloudApiUnavailable` in cloudApi (mirror the
    licence provider).

- [ ] **Step 1: Write failing tests**
  - Codec: all fields round-trip.
  - Codec: an unknown key `futureField` survives decode → encode.
  - Codec: dates are stored as `YYYY-MM-DD` (calendar dates, like the
    licence).
  - Repo, in-memory Drift as in `local_insurance_repository_contacts_test`:
    - `getCard()` is null at first;
    - saving twice keeps exactly one note in the catalog;
    - `noteUuid()` equals that note's uuid;
    - photos are stored on the note's attachments like the licence.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement by mirroring `driver_licence_codec.dart` / `local_driver_licence_repository.dart`.**
- [ ] **Step 4: Run, expect PASS.**
- [ ] **Step 5: Commit** — `feat(health): health card model and storage`

### Task 3: Expiry on the calendar

**Files:**
- Modify: `lib/features/calendar/contract/dated_note.dart` (`LinkedKind.healthCardExpiry`, `const kLinkedSubsystemHealthCard = 'healthCard'`)
- Create: `lib/features/health/data/health_card_dated_source.dart`
- Modify: `lib/features/calendar/linked/dated_note_sources_provider.dart`, `lib/features/calendar/presentation/linked_event_title.dart`, ARBs (`calendarLinkedHealthCardExpiry`: en "Health card expires" / zh "健康卡到期")
- Test: `test/features/health/data/health_card_dated_source_test.dart`

**Interfaces:**
- Consumes: Task 2 repository.
- Produces: `HealthCardDatedSource(IHealthCardRepository Function() repo)`.
  - It gives one `DatedItem(key: 'healthCard:expiry', kind: LinkedKind.healthCardExpiry, date: AllDay(y,m,d), owner: EventOwner(subsystem: 'healthCard', noteUuid: 'self'))`.
  - It gives none without an expiry.
  - `locationOf` → `'/health/card'`.

- [ ] **Step 1: Write failing tests**
  - A card with expiry 2029-05-12 → one item with that day.
  - No expiry → none.
  - No card → none.
  - `locationOf` → `/health/card`.
  - Every `LinkedKind` has a title (extend the existing title test, if
    any, to include the new kind).
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement**; add the source to `datedNoteSourcesProvider`.
- [ ] **Step 4: Run, expect PASS**, plus `flutter test test/features/calendar`.
- [ ] **Step 5: Commit** — `feat(health): health card expiry on the calendar`

### Task 4: Reading the card on the phone

**Files:**
- Create: `lib/features/doc_scan/domain/ids/health_card_draft.dart`, `lib/features/doc_scan/data/ids/health_card_parser.dart`, `lib/features/doc_scan/domain/ids/health_card_type.dart`
- Modify: `lib/features/doc_scan/providers/doc_scan_providers.dart` (`healthCardTypeProvider`)
- Test: `test/features/doc_scan/data/ids/health_card_parser_test.dart`, `test/features/doc_scan/domain/ids/health_card_type_test.dart`

**Interfaces:**
- Produces:
  - `HealthCardDraft implements DocDraft { String? number; String? versionCode; DateTime? issuedDate; DateTime? expiryDate; String? province; }`.
  - `HealthCardDraft? parseHealthCardText(List<String> lines)`.
  - `HealthCardType implements DocumentType<HealthCardDraft>`:
    - id `healthCard`;
    - `PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front','back'])`;
    - `sensitiveImages` true;
    - `DocAiPolicy.never`;
    - readers `[HealthCardParserReader]`;
    - check passes on number or expiry;
    - merge is field-wise.

- [ ] **Step 1: Write failing parser tests** (synthetic text).
  - `1234 567 890 AB` → number `1234567890`, version `AB` (Review
    Focus 1).
  - `1234-567-890-XY` → `1234567890`, `XY`.
  - `ISS/DÉL 2024-05-12` and `EXP/EXP 2029-05-12` → issued and expiry.
  - `EXP 12-MAY-2029` → 2029-05-12.
  - `ONTARIO` / `Ontario` anywhere → province `Ontario`.
  - Nine or eleven digits → no number.
  - Unrelated text → null.
- [ ] **Step 2: Write failing type tests.**
  - `sensitiveImages` is true.
  - `aiPolicy` is never.
  - The readers contain no `ReaderKind.ai` in every mode.
- [ ] **Step 3: Run, expect FAIL.**
- [ ] **Step 4: Implement.** The reader is on-device (`ctx.ocr()`); the type uses the existing `scanPipelineProvider` (Latin).
- [ ] **Step 5: Run, expect PASS.**
- [ ] **Step 6: Commit** — `feat(doc_scan): read a health card on the phone`

### Task 5: Health card screens, scan and renew

**Files:**
- Create: `lib/features/health/states/health_card_state.dart`
- Create: `lib/features/health/presentation/screens/health_card_screen.dart` (read view)
- Create: `lib/features/health/presentation/screens/health_card_edit_screen.dart`
- Create: `lib/features/health/domain/apply_health_card_scan.dart`
- Modify: router (`/health/card`, `/health/card/edit?renew=1`), `help_registry.dart` (`HelpId.healthCard`, `HelpId.healthCardEdit`), ARBs
- Test: `test/features/health/domain/apply_health_card_scan_test.dart`, `test/features/health/presentation/health_card_screens_test.dart`

**Interfaces:**
- Consumes: Tasks 2–4.
- Produces:
  - `({HealthCard card, Set<String> notRead, int filled}) applyHealthCardScan({required HealthCard current, required HealthCardDraft draft, required bool renew})`.
    - Not renewing: fill empty fields only.
    - Renewing: replace number (if read and different), version code,
      issued and expiry with read values.
    - `notRead` lists the renewing fields the draft lacked: `number`,
      `versionCode`, `issuedDate`, `expiryDate`. Those keep their old
      values.
  - `healthCardStateProvider`: `AsyncNotifier<HealthCard?>` with
    `save(HealthCard, {PickedImageBytes? front, back, bool removeFront, removeBack})`.
    - The two-phase photo save follows `driver_licence_state.dart`.
    - Old refs are deleted after the write.
  - Widget keys:
    - `health-card-scan`;
    - `health-card-renew`;
    - `health-card-edit`;
    - `health-card-copy-number`;
    - `health-card-not-read-<field>`;
    - `health-card-expiry-unchanged-warning`.

- [ ] **Step 1: Write failing tests**
  - `applyHealthCardScan`:
    - Not renewing: a typed number is kept and empty fields are filled.
    - Renewing: a new version code and expiry replace the old ones.
    - Renewing with no expiry read: the old expiry is kept and
      `notRead == {'expiryDate'}` (Review Focus 2).
    - A draft with nothing → `filled == 0`, and every renew field is in
      `notRead`.
  - Widget (fake scanner, fake vault):
    - The read view shows the masked number (`•••••••890`), and Copy
      copies the full number.
    - With the vault locked, `VaultLockedNotice` shows (Review Focus 4).
    - Renew with a draft missing the expiry: `health-card-not-read-expiryDate`
      shows. Saving with the old expiry shows
      `health-card-expiry-unchanged-warning`, and save still succeeds.
      The stored expiry is unchanged.
    - Scan on the edit screen fills only empty fields; the snackbar says
      "Filled N fields from the card" or the already-matches message.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
  - **Capture:**
    - iOS: `documentScannerProvider.scan()` (front + back pages).
    - Elsewhere: `imageByteSourceProvider.pick(camera)` twice (front,
      then back).
    - Scans run through `scanPipelineProvider` + `healthCardTypeProvider`
      (no consent sheet: AI never).
  - **ARB keys (en / zh):**
    - `healthCardTitle` Health card / 健康卡
    - `healthCardAdd` Add health card / 添加健康卡
    - `healthCardProvince` Province / 省份
    - `healthCardNumber` Health number / 健康卡号
    - `healthCardVersion` Version code / 版本码
    - `healthCardIssued` Issued / 签发日期
    - `healthCardExpires` "Expires {date}" / "{date} 到期"
    - `healthCardExpired` Expired / 已过期
    - `healthCardScan` Scan card / 扫描健康卡
    - `healthCardRenew` Renew / 换新卡
    - `healthCardNotRead` "Not read from the card, check this" / "未从卡上读到，请核对"
    - `healthCardExpiryUnchanged` "The expiry date is still the old card's" / "到期日期仍是旧卡的日期"
    - `healthCardScanFilled` "Filled {count} fields from the card" / "已从卡上填写 {count} 项"
    - `healthCardScanMatches` "Read the card. The form already matches." / "已读取健康卡。表单内容已一致。"
    - `healthCardScanNothing` "Couldn't read the card" / "无法识别健康卡"
    - `healthCardNumberCopied` Number copied / 已复制卡号
  - **Help entries:** card screen (Renew, Copy number); edit screen (Scan
    card, Photos).
- [ ] **Step 4: Run, expect PASS**, plus `flutter test test/features/health test/core/help`.
- [ ] **Step 5: Commit** — `feat(health): health card screens with scan and renew`

### Task 6: Health hub and dashboard tile

**Files:**
- Create: `lib/features/health/presentation/screens/health_hub_screen.dart`
- Modify: `lib/features/dashboard/domain/home_tiles.dart` (Health tile, route `health`, icon `🩺`, title via `homeTileTitle` → `l.healthTitle`), router (`/health`), launcher registry (a Health destination), `help_registry.dart` (`HelpId.healthHub`), ARBs (`healthTitle` Health / 健康, `healthHubCardUnavailable` "Not available in Cloud API mode" / "云端 API 模式下不可用")
- Test: `test/features/health/presentation/health_hub_screen_test.dart`, extend the dashboard home-tiles test

**Interfaces:**
- Consumes: Task 5 `healthCardStateProvider`, existing glucose/activity routes.
- Produces:
  - Route `/health`.
  - Keys `health-hub-card`, `health-hub-glucose`, `health-hub-activity`.

- [ ] **Step 1: Write failing tests**
  - No card: `health-hub-card` reads "Add health card".
  - A card expiring in the future: it shows the province, the masked
    number and "Expires ‹date›".
  - A past expiry: "Expired".
  - Cloud API mode: "Not available in Cloud API mode", with no exception
    (Review Focus 5).
  - Tapping glucose/activity navigates to `/glucose` and
    `/activity?area=health` (or `/activity` if the log has no area
    filter; follow what exists).
  - `homeTiles` contains route `health`, and still contains `glucose` and
    `activity`.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run, expect PASS**, plus full `flutter test` and `flutter analyze`.
- [ ] **Step 5: Commit** — `feat(health): Health hub with the health card, glucose and activity`

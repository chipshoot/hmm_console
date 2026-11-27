# Document scan module (doc_scan) — design

Status: draft for owner review · 2026-11-27 · branch `feat/doc-scan`

Builds on:
- `2026-07-01-receipt-scan-autofill-design.md`
- `2026-07-08-receipt-line-item-reconciliation-design.md`
- `2026-09-04-document-scanner-design.md`
- `2026-09-08-id-extraction-spike.md`
- the LLM calling module (`2026-11-25-llm-calling-module-design.md`, #97)

## 1. Intent

The bring-your-own-key AI module (#97) is merged, so the app can now read
documents well. Rather than add a second one-off scanner for fuel receipts,
the owner wants **one document-scan module behind one interface**. It
should serve every "scan a paper thing to fill a form" feature: receipts
(service, fuel) and identity documents (driver's licence today; health card
and passport next).

The owner's key idea is **remembering receipt types**. Once the app has
scanned a Costco or Petro-Canada receipt, it should recognise the next one
from that store and pick out the fields quickly. The owner chose
**on-device first**: a known store is read on the phone (free, offline,
private), and the AI provider is the fallback, and the place where a store
is learned.

Who it is for: the household's life admin, logging fill-ups and services
with as little typing as possible, without giving up the privacy promise
(ADR 0001).

## 2. Goals

- G1. Turn `lib/features/receipt_scan/` into `lib/features/doc_scan/`, with
  one `DocumentType` interface. Receipts and ID documents are both
  document types.
- G2. **Fuel receipt** scan on the gas log form, with **store profiles**:
  on-device reading for known stores, checked by arithmetic, and the AI
  provider as fallback. The AI provider also drafts the store's profile.
- G3. The **service receipt** scan moves onto the module with **unchanged
  behaviour**. Its tests keep passing, with only their import paths updated.
- G4. The **driver's licence** scan moves onto the module's shared capture
  and page plan with **unchanged behaviour**.
- G5. ID document types **never** reach any AI provider.
- G6. A **Keep receipt** switch on the gas log form decides whether the
  scanned image is saved with the log. It starts at the last choice, which
  syncs across devices.
- G7. Store profiles sync across the owner's devices. A **Settings → Scan
  profiles** screen lists them and can delete them.

## 3. Non-goals (this round)

- Health card and passport types. Each gets its own short spec next; this
  design must fit them (§7), but builds neither.
- Reading fields from the licence (barcode/MRZ). That waits on the ID
  extraction spike results, which have not been run yet.
- A "self-hosted / private engine" flag on AI engines. The owner wants IDs
  readable by AI **only** once a self-hosted LLM exists; §6.4 marks where
  that goes.
- Gas log attachments in `cloudApi` mode (the API has none; same rule as
  service records).
- Fuel receipt support in the Hmm server's cloud AI endpoint
  (`/receipts/extract` is service-shaped).
- Position-based ("coordinates on the page") templates.

## 4. Anti-goals

- **Silent auto-fill.** Every scan fills the form for review; nothing is
  saved without the user tapping Save.
- **Running code from a profile.** Profiles are data only: literal label
  strings plus value types from a fixed list. No regexes or scripts written
  by the AI are executed.
- **Sending an ID document to AI**, by any path.
- **Regressing the service receipt or licence scans.**

## 5. Approaches considered

- **A. Reshape `receipt_scan` into `doc_scan` in place** — *chosen by the
  owner.* One module, one consent path, one settings home. The cost is
  touching a working feature, guarded by its ~81 existing tests.
- B. A new `doc_scan` module beside `receipt_scan`. Lower risk now, but
  two modules and two consent paths would live side by side for a while,
  the drift the owner wants to avoid.
- C. Document types fully as data (schemas, prompts, form mapping in
  saved definitions). Most flexible, but every type fills a real form with
  its own rules, so most of the logic stays code behind a harder-to-test
  layer. The part genuinely worth making data — store profiles — is data
  under A.

## 6. Design

### 6.1 Module shape

```
lib/features/doc_scan/
  domain/   document_type.dart, page_plan.dart, scan_input.dart,
            scan_pipeline.dart, doc_ai_policy.dart
            receipts/service/   (moved: ReceiptDraft, applyDraft, reconcile…)
            receipts/fuel/      FuelReceiptDraft, fuel_checks.dart,
                                apply_fuel_draft.dart
            profiles/           ScanProfile, profile_matcher.dart,
                                profile_parser.dart, profile_learning.dart
            ids/                driver_licence_type.dart
  data/     on_device_ocr (shared text recognition), service readers (moved),
            fuel readers, scan_profile_repository.dart
  providers/  mode + extractor providers (moved), scanProfilesProvider
  presentation/ settings section (moved), scan_profiles_screen.dart,
                run_scan_with_consent.dart (shared form helper)
```

`receipt_scan` names that other features import are moved, not
duplicated. No `receipt_scan` directory remains.

### 6.2 Core interfaces (summary — binding signatures in §6.10)

- `PagePlan { int minPages; int? maxPages; List<String> pageLabels }` with
  `assign(List<PickedImageBytes>) → AssignedPages { pages, ignoredCount }`.
  The licence uses `PagePlan(min 1, max 2, [front, back])`, which reproduces
  `LicenceScanPages` exactly: page 0 is the front, page 1 the back, extras
  counted and ignored. A fuel receipt uses `PagePlan(min 1, max 1)`.
- `ScanInput { bytes, contentType, sensitive }` (today's `ReceiptInput`,
  renamed).
- `DocAiPolicy { allowed, never }`. Its doc comment states that a future
  `privateEngineOnly` value arrives together with a self-hosted engine flag
  (§6.4).
- `DocumentType<D>`:
  - `id` (wire string: `serviceReceipt`, `fuelReceipt`, `driverLicence`)
  - `pagePlan`
  - `sensitiveImages` (bool; true for IDs)
  - `aiPolicy`
  - `readers` (ordered `List<DocReader<D>>`)
  - `check(D) → CheckResult`
  - `merge(D a, D b) → D` (fills a's gaps from b)
- `DocReader<D>`: `Future<D?> read(ScanInput, ReadContext)`. A reader
  returns null when it has nothing; throws only for real failures (consent,
  network).
- `CheckResult { bool passed; List<String> problems }`. A type with no
  self-check returns passed.

### 6.3 Pipeline

`scanDocument(type, input, ctx)`:

1. Run readers in order. The first draft that passes `check` wins.
2. A draft that fails `check` is kept as the **best partial**, and the next
   reader runs.
3. A reader whose `aiPolicy` requirement is not met is **never
   constructed**: `ReadContext` builds AI readers only when
   `type.aiPolicy == allowed`.
4. If no draft passes, the best partial (merged across readers) is
   returned, flagged `unchecked`, and the form says "check these values".
5. AI readers run only when the device's extraction mode allows AI.

Extraction mode stays where it is today: a per-device setting
(`AppSettings.receiptExtractorMode`), with values `onDevice`, `cloudAi`,
`provider`. For each type:

| Type | Reader order | onDevice mode | provider mode | cloudAi mode |
|---|---|---|---|---|
| serviceReceipt | as today (one reader chosen by mode) | OCR parser | LLM | Hmm API |
| fuelReceipt | profile reader → AI reader | profile reader, then OCR parser only | profile reader → LLM | profile reader only *(server lacks a fuel schema)* |
| driverLicence | none this round | — | — | — |

The service receipt keeps today's single-reader behaviour exactly (G3).
Only the fuel receipt uses the multi-reader chain.

### 6.4 ID documents and AI (owner decision)

- ID types declare `aiPolicy: never`. The pipeline never builds an AI
  reader for them. Their `ScanInput.sensitive` is true, so `LlmClient`
  (which refuses sensitive requests before any I/O) and `ApiLlmExtractor`
  refuse too. That is two independent guards.
- **Future exception** (not built): when the owner runs a self-hosted LLM,
  add a `private` flag to `LlmEngine` and a `privateEngineOnly` policy that
  routes only to such engines. The `containsSensitive` guard then needs a
  matching, deliberate change. A test pins that today no engine
  configuration lets an ID through.

### 6.5 Fuel receipt draft and checks

`FuelReceiptDraft`:

- `stationName`, `stationAddress`, `date` (with time if printed)
- `volume` + `volumeUnit` (`L` | `gal`), `unitPrice` (per unit, in currency
  units), `subtotal` (pre-discount fuel amount), `discounts` (`[{label,
  amount}]`), `total` (amount paid), `currency`
- `grade` (as printed), `receiptNumber`, `rawText`, `profileId?`

`fuelChecks(draft)` passes when:

- `volume × unitPrice ≈ subtotal` (or `≈ total` when there is no
  subtotal), within `max(0.02, 0.5 %)`; and
- if discounts are present, `subtotal − Σdiscounts ≈ total` within 0.02.

**Cents per litre.** Canadian pumps print prices like `159.9 ¢/L`. When the
check fails with `unitPrice` but passes with `unitPrice / 100`, the
divided value is used, and the profile records `priceInCents: true`.

### 6.6 Store profiles

`ScanProfile` (JSON, synced):

- `id` (uuid), `docType` (`fuelReceipt`), `name` (e.g. "Costco Gas"),
  `matchKeywords` (literal strings, e.g. `COSTCO WHOLESALE`)
- `fields`: map of field name → `FieldRule { labels: [literal strings],
  valueType: money|volume|unitPrice|date|text|integer, position:
  sameLine|nextLine }`
- `priceInCents`, `currency?`
- `gradeMap` (printed → owner's grade, e.g. `REG` → `Regular`)
- `stationId?` (the owner's saved `GasStation`)
- `discountLabels` (literal strings)
- `status`: `draft` | `trusted`; `createdBy`: `ai` | `device` (see
  learning steps 1 and 4)

**Matching** (`profile_matcher.dart`): normalise the OCR text (upper case,
collapsed spaces). A profile matches when any keyword occurs. The most
matched keywords wins; ties go to the most recently used.

**Parsing** (`profile_parser.dart`): for each field rule, find the first
line containing one of its labels (case-insensitive), then take the first
value of `valueType` from that line or the next. Value types are fixed
extractors written in Dart, so the parser never runs patterns supplied by a
profile.

**Learning** (`profile_learning.dart`):

1. **No profile matched, AI ran.** The AI response schema for fuel
   receipts asks for the fields *and* a `profile` block (keywords, label
   strings per field, price-in-cents). It is saved as a `draft` profile.
2. **On Save of the gas log**, the draft is replayed on the same OCR text.
   If it reproduces every value the user kept, it becomes `trusted`.
   Otherwise the field rules that disagreed are dropped, and the profile
   stays `draft`.
3. **Only trusted profiles** let the pipeline skip the AI.
   - **Provider mode, draft profile:** the draft is tried first, but the AI
     still runs. The **AI result fills the form**, and the draft's result
     is only compared. The AI's `profile` block updates the draft field by
     field: rules that agreed are kept, the others are replaced.
   - **onDevice / cloudAi mode, draft profile:** a draft result that passes
     `fuelChecks` fills the form, flagged "from a new store profile —
     check".
   - **Becoming trusted happens only through Save-replay (step 2).** In
     provider mode the AI must also have agreed on that scan. In the other
     modes, two Save-replay matches on separate scans are needed.
4. **Learning on the device from Save** (owner decision 2a), for every
   mode, when no profile matched:
   - Requires OCR text, so it works for images only. A PDF is read only by
     the AI.
   - For each value the user kept, find the receipt lines that contain it
     (formatted variants: `45.123`, `45.12`, `1.599`, `159.9`, `61.20`,
     `$61.20`, dates in the printed formats).
   - A field is learned only when exactly one line holds its value. The
     label is the words on that line, or on the line above when the value
     line has none.
   - Keywords are taken from the receipt's first lines that aren't numbers:
     the store header. With no usable header, no profile is created.
   - The result is saved as a `draft` profile with `createdBy: device`.
     Trust follows step 3.
5. **User corrections** at save time update `gradeMap` and `stationId` when
   the user changed those fields.
6. **A trusted profile whose result fails the checks three times in a row**
   drops back to `draft`.

**Storage and sync:**

- A new SyncableSettings key `docScan.profiles` (JSON string), following
  the `ai.*` pattern. It holds **definitions only**: keywords, rules,
  mappings, status.
- **Usage counters stay on each device** (`successCount`, `failStreak`,
  `lastUsed`, the replay-match count), in SharedPreferences keyed by
  profile id. A scan then never bumps the synced bundle. Only learning
  events (created, trusted, demoted, rules changed, mapping changed) write
  `docScan.profiles`.
- Cap of 50 profiles, least recently used evicted.
- The bundle is whole-bundle last-writer-wins. A profile learned on two
  devices at the same moment may lose one copy, which costs one more AI
  scan. That is accepted.
- No receipt text or values are stored in a profile: only labels,
  keywords, and the owner's mappings.

**Settings → Scan profiles** (`/settings/scan-profiles`):

- A list showing name, status, scan count and last used.
- Swipe or menu to delete, with `showUndoableAction`.
- A help entry and a `HelpButton`, per the screen rules.
- Cupertino on iOS, Material on Android.

### 6.7 Gas log form

- **Scan receipt** card at the top of the form. It uses the same sheet as
  service records (Take photo / Choose photo / Choose PDF). PDF is enabled
  only when the AI provider can read PDFs (`receiptPdfSupported`), and is
  never read on the device.
- **Applying a draft** follows the same rule as service receipts: fill only
  empty fields, never overwrite. **"Empty"** on a new log includes the
  untouched defaults: date = today, grade = `Regular`, and the
  auto-calculated total. The form tracks which fields the user touched.
  When editing an existing log, no field counts as empty except blank
  ones. Then a snackbar: "Filled N fields — review
  before saving", plus "values didn't add up" when the draft is `unchecked`.
  - date
  - fuel (converted to the user's fuel unit)
  - unit price (converted likewise)
  - **total price = `total`, the amount paid** (owner decision 1a). The
    form's total is normally fuel × unit price, but a scan that sets the
    total marks it as manually set, so the auto-calculation doesn't
    overwrite the amount paid.
  - grade (via `gradeMap`, else an exact match to an existing grade option,
    else left)
  - receipt number, in a **new optional Receipt # field** on the form. This
    also fixes an existing bug: editing a log currently drops its stored
    `receiptNumber`.
  - currency: never converted. If the receipt's currency differs from the
    gas log setting, the snackbar says so.
  - station:
    - the profile's `stationId`, else
    - a saved station whose name contains the printed name (or vice versa),
      else
    - left empty, with the snackbar naming the station it read.
- **Discounts** (owner decision 1a): detected discounts are written into
  the **comment** as one line, e.g. `Discounts: Costco member −1.20`. If
  the comment already has text, the line is appended. `GasLog.discounts`
  and `totalCostAfterDiscounts` are not written.
- **Keep receipt** switch:
  - Appears once a receipt was scanned or picked.
  - On: the image (or PDF) is saved with the log on Save.
  - Off: it is dropped after reading.
  - Its starting value is the last choice, stored as SyncableSettings key
    `docScan.keepReceipt` (bool, default on).
  - Hidden in cloudApi.
- **Attachments**:
  - Gas logs gain the service-record attachment projection: a
    `NoteAttachments attachments` field on `GasLog`, projected from
    `note.effectiveAttachments` in `LocalGasLogRepository`, and written on
    create/update.
  - A save flow modelled on `mutate_service_record_state.dart`: persist
    pending picks, merge refs, delete removed bytes after the write.
  - The form shows an `AttachmentsSection` for the kept receipt (view /
    remove).
  - Receipts are not sensitive. They follow the same vault rules as service
    record receipts.
- **Consent**: the existing per-host consent retry, moved from the service
  record form into the shared `runScanWithConsent` helper and used by both
  forms.
- **LLM purpose**: `receipts` for both receipt types, so one route picks
  the engine. *(My call.)*

### 6.8 Service receipt (moved, unchanged)

`serviceReceipt` wraps today's readers and `applyDraft` unchanged. One
existing quirk is kept: a picked file is attached before reading and stays
attached if the scan fails. `/receipts/extract` and its `cloudAi` path are
unchanged.

### 6.9 Driver's licence (moved, unchanged)

`driverLicence` type:

- `PagePlan(1..2, [front, back])`, `sensitiveImages: true`,
  `aiPolicy: never`, no readers.
- The licence screen's `_scan()` keeps its order: unlock the vault, scan,
  assign pages, snackbar for ignored pages, persist as sensitive on save.
  Only `LicenceScanPages` is replaced by `PagePlan.assign`.
- `licence_scan_mapping_test.dart`'s four cases are re-expressed against
  `PagePlan` with identical expectations.

### 6.10 Contracts and class structure

These are the binding interfaces. Names and signatures are fixed by this
spec; the bodies are the builder's. Every contract lists the invariants a
test must pin.

#### 6.10.1 Core (`doc_scan/domain/`)

```dart
/// Whether a document type may ever reach an AI reader.
/// A future `privateEngineOnly` arrives with a self-hosted engine flag (§6.4).
enum DocAiPolicy { allowed, never }

/// Where a reader runs. The pipeline filters on this, never on class names.
enum ReaderKind { onDevice, ai }

/// Which reader produced a draft (shown in review, used by learning).
enum DraftSource { profile, onDeviceParser, provider, cloudAi, machineReadable }

/// Bytes of one scanned page or file (today's ReceiptInput, renamed).
final class ScanInput {
  const ScanInput({required this.bytes, required this.contentType, this.sensitive = false});
  final Uint8List bytes;
  final String contentType; // image/jpeg|png|heic|webp or application/pdf
  final bool sensitive;
  bool get isPdf;
}

/// How many pages a document has and what each is called.
final class PagePlan {
  const PagePlan({required this.minPages, this.maxPages, this.pageLabels = const []});
  final int minPages;
  final int? maxPages;      // null = unbounded
  final List<String> pageLabels;
  AssignedPages assign(List<PickedImageBytes> scanned);
}

final class AssignedPages {
  final List<PickedImageBytes> pages;  // at most maxPages, scan order kept
  final int ignoredCount;              // scanned.length - pages.length
  PickedImageBytes? at(int index);     // null when not scanned
}

/// Every draft a reader produces.
abstract interface class DocDraft {
  DraftSource get source;
  String? get rawText;
  /// True when no field was found (a reader returns null instead of this).
  bool get isEmpty;
}

final class CheckResult {
  const CheckResult.passed() : passed = true, problems = const [];
  const CheckResult.failed(this.problems) : passed = false;
  final bool passed;
  final List<String> problems; // stable codes, e.g. 'volumeTimesPrice', not prose
}

/// One way of reading a document.
abstract interface class DocReader<D extends DocDraft> {
  ReaderKind get kind;
  /// Returns null when it found nothing. Throws only for real failures
  /// (LlmException incl. consent, ReceiptExtractionException).
  Future<D?> read(ScanInput input, ReadContext ctx);
}

/// A kind of document: its pages, readers, checks and AI policy.
abstract interface class DocumentType<D extends DocDraft> {
  String get id;                 // wire: serviceReceipt | fuelReceipt | driverLicence
  PagePlan get pagePlan;
  bool get sensitiveImages;
  DocAiPolicy get aiPolicy;
  /// Ordered readers for this context. MAY return AI readers; the pipeline
  /// removes them when aiPolicy == never or the mode forbids AI.
  List<DocReader<D>> readers(ReadContext ctx);
  CheckResult check(D draft);
  /// Fields missing in [primary] are taken from [fallback]; never overwrites.
  D merge(D primary, D fallback);
}

/// Per-scan context, built once by the pipeline.
final class ReadContext {
  final ReceiptExtractorMode mode;          // device setting (§6.3)
  final Future<OcrText?> Function() ocr;    // lazy, memoised: one recognition per scan
  final List<ScanProfile> profiles;         // snapshot for this docType
  final Map<String, ProfileUsage> usage;    // per-device counters
  bool get aiAllowedByMode;                 // provider (and cloudAi for service)
}

sealed class ScanOutcome<D extends DocDraft> {}
final class ScanChecked<D extends DocDraft> extends ScanOutcome<D> {
  final D draft; final ReaderKind via; final ScanProfile? profile;
}
final class ScanUnchecked<D extends DocDraft> extends ScanOutcome<D> {
  final D bestPartial; final List<String> problems; final ScanProfile? profile;
}
final class ScanEmpty<D extends DocDraft> extends ScanOutcome<D> {}

/// Runs a document type's readers. The only entry point forms use.
abstract interface class ScanPipeline {
  Future<ScanOutcome<D>> run<D extends DocDraft>(DocumentType<D> type, ScanInput input);
}
```

**Pipeline invariants** (each is a test):
1. Readers run in the order `readers()` returns; the first draft whose
   `check` passes returns `ScanChecked` and no later reader runs.
2. When `type.aiPolicy == never`, no reader with `kind == ai` is invoked,
   whatever `readers()` returns, and `input.sensitive` is forced true.
3. When `!ctx.aiAllowedByMode`, no `ai` reader is invoked.
4. A failing draft is merged into the best partial (`merge(best, next)`);
   if nothing passes, `ScanUnchecked(bestPartial)`; if every reader
   returned null, `ScanEmpty`.
5. Exceptions from a reader propagate unchanged (the form's consent helper
   handles them); the pipeline never swallows `LlmException`.
6. OCR runs at most once per scan, however many readers ask for it.

#### 6.10.2 Text recognition (`doc_scan/data/`)

```dart
final class OcrText {
  const OcrText(this.lines);
  final List<String> lines;          // top-to-bottom reading order
  String get normalized;             // upper case, single spaces, joined by \n
}

abstract interface class TextRecognizer {
  /// Images only. Returns null for a PDF. Wraps ML Kit (today's RecognizeText).
  Future<OcrText?> recognize(ScanInput input);
}
```

#### 6.10.3 Store profiles (`doc_scan/domain/profiles/`, `doc_scan/data/`)

```dart
enum ValueType { money, volume, unitPrice, date, text, integer }
enum RulePosition { sameLine, nextLine }
enum ProfileStatus { draft, trusted }
enum ProfileOrigin { ai, device }

final class FieldRule {
  final List<String> labels;   // literal, matched case-insensitively
  final ValueType valueType;
  final RulePosition position;
}

/// Synced definition. Immutable; changes go through copyWith + repository.
final class ScanProfile {
  final String id;                         // uuid
  final String docType;                    // 'fuelReceipt'
  final String name;
  final List<String> matchKeywords;
  final Map<FuelField, FieldRule> fields;
  final bool priceInCents;
  final String? currency;
  final Map<String, String> gradeMap;      // printed -> owner's grade
  final String? stationId;
  final List<String> discountLabels;
  final ProfileStatus status;
  final ProfileOrigin origin;
  Map<String, dynamic> toJson();
  factory ScanProfile.fromJson(Map<String, dynamic> j); // tolerant: bad rule -> dropped
}

/// Per-device counters; never synced.
final class ProfileUsage {
  final int successCount, failStreak, replayMatches;
  final DateTime? lastUsed;
}

abstract interface class ScanProfileRepository {     // SyncableSettings 'docScan.profiles'
  Future<List<ScanProfile>> forDocType(String docType);
  Stream<List<ScanProfile>> watch(String docType);
  Future<void> upsert(ScanProfile profile);           // enforces the 50 cap, LRU by usage
  Future<void> delete(String id);
}

abstract interface class ProfileUsageStore {          // SharedPreferences, per device
  Future<Map<String, ProfileUsage>> all();
  Future<void> recordScan(String id, {required bool passed});
  Future<void> recordReplayMatch(String id);
  Future<void> forget(String id);
}

/// Fixed value extractors; the only code that turns text into values.
abstract final class ValueExtractors {
  static Object? extract(ValueType type, String line);
}

final class ProfileMatcher {
  ScanProfile? match(OcrText text, List<ScanProfile> profiles, Map<String, ProfileUsage> usage);
}

final class ProfileParser {
  FuelReceiptDraft? parse(OcrText text, ScanProfile profile);  // source: profile
}

/// What learning decided; the caller persists it.
final class ProfileUpdate {
  final ScanProfile profile;      // new or changed definition
  final bool definitionChanged;   // false -> only counters move
  final bool replayMatched;
}

final class ProfileLearner {
  ScanProfile fromAi(OcrText text, AiProfileBlock block);            // status draft, origin ai
  ScanProfile? fromSave(OcrText text, FuelSavedValues saved);        // status draft, origin device
  ProfileUpdate afterSave(ScanProfile profile, OcrText text, FuelSavedValues saved,
      {required bool aiAgreed, required ProfileUsage usage});
  ProfileUpdate afterFailedCheck(ScanProfile profile, ProfileUsage usage); // 3 -> demote
}
```

**Profile invariants:** `ScanProfile` holds no receipt values;
`ValueExtractors` is the only text-to-value code (no patterns from
profiles); a counter change never writes `docScan.profiles`;
`fromJson` never throws on a malformed rule (drops it).

#### 6.10.4 Fuel receipt (`doc_scan/domain/receipts/fuel/`)

```dart
enum FuelField { stationName, stationAddress, date, volume, unitPrice,
                 subtotal, total, grade, receiptNumber }
enum VolumeUnit { litre, gallon }

final class FuelDiscount { final String label; final double amount; }

final class FuelReceiptDraft implements DocDraft {
  final DraftSource source;
  final String? stationName, stationAddress, grade, receiptNumber, currency, rawText;
  final DateTime? date;
  final double? volume, unitPrice, subtotal, total;
  final VolumeUnit? volumeUnit;
  final List<FuelDiscount> discounts;
  final String? profileId;
  FuelReceiptDraft copyWith({...});
}

/// Pure. Also returns the unit price it accepted (÷100 when ¢/L fits).
FuelCheck fuelChecks(FuelReceiptDraft d);
final class FuelCheck { final CheckResult result; final double? acceptedUnitPrice; final bool usedCents; }

final class FuelReceiptType implements DocumentType<FuelReceiptDraft> { /* id 'fuelReceipt',
  PagePlan(1,1), sensitiveImages false, aiPolicy allowed,
  readers: [ProfileFuelReader, GeneralFuelParserReader, LlmFuelReader] */ }

final class ProfileFuelReader implements DocReader<FuelReceiptDraft> {}       // onDevice
final class GeneralFuelParserReader implements DocReader<FuelReceiptDraft> {} // onDevice
final class LlmFuelReader implements DocReader<FuelReceiptDraft> {}           // ai; purpose 'receipts';
                                                                              // response = fields + AiProfileBlock

/// What the form holds; `touched` marks fields the user edited.
final class FuelFormValues {
  final DateTime date; final double? fuel, unitPrice, totalPrice;
  final String grade; final String? receiptNumber, comment; final GasStation? station;
  final Set<FuelField> touched;
  final bool isNew;
}

final class FuelApplyContext {
  final VolumeUnitSetting fuelUnit; final CurrencyCode currency;
  final List<GasStation> stations; final List<String> gradeOptions; final ScanProfile? profile;
}

final class FuelApplyResult {
  final FuelFormValues values; final int filledCount;
  final bool totalSetManually;            // stops fuel x price auto-calc
  final String? unmatchedStationName;     // for the snackbar
  final String? discountLine;             // appended to comment
  final bool currencyMismatch;
}

/// Pure. Fill-only-empty; on a new log untouched defaults count as empty.
FuelApplyResult applyFuelDraft(FuelFormValues form, FuelReceiptDraft draft, FuelApplyContext ctx);

/// What the user saved, for learning.
final class FuelSavedValues { final Map<FuelField, Object?> values; final String? stationId; final String grade; }
```

#### 6.10.5 Service receipt and licence (moved)

```dart
// ReceiptDraft gains `implements DocDraft` (source maps from ReceiptExtractorMode).
final class ServiceReceiptType implements DocumentType<ReceiptDraft> { /* id 'serviceReceipt',
  PagePlan(1, null), aiPolicy allowed, readers: exactly one, chosen by mode,
  check(): always passed  -> identical to today's single-extractor behaviour */ }

/// Adapts today's ReceiptExtractor implementations without changing them.
final class ExtractorReader implements DocReader<ReceiptDraft> {
  ExtractorReader(this.extractor, this.kind);
  final ReceiptExtractor extractor; final ReaderKind kind;
}

final class LicenceDraft implements DocDraft {}  // empty this round; fields arrive with readers
final class DriverLicenceType implements DocumentType<LicenceDraft> { /* id 'driverLicence',
  PagePlan(1, 2, ['front','back']), sensitiveImages true, aiPolicy never, readers: [] */ }
```

`applyDraft`, `ScanFormValues`, `reconcileLineItem` and every
`ReceiptExtractor` implementation keep their signatures.

#### 6.10.6 Presentation and providers

```dart
/// Runs a scan with today's consent retry: on LlmConsentRequired shows
/// showLlmConsentSheet for the engine routed to [purpose], retries once on
/// accept, returns null on decline. Other LlmExceptions become a
/// localized message via llmErrorMessage. No WidgetRef/BuildContext use
/// after an await without a mounted check.
Future<ScanResultOrMessage<D>?> runScanWithConsent<D extends DocDraft>(
  BuildContext context, WidgetRef ref,
  Future<ScanOutcome<D>> Function() run, {String purpose = 'receipts'});

// Providers
final textRecognizerProvider      = Provider<TextRecognizer>(...);
final scanProfileRepositoryProvider = Provider<ScanProfileRepository>(...);
final profileUsageStoreProvider   = Provider<ProfileUsageStore>(...);
final scanPipelineProvider        = Provider<ScanPipeline>(...);
final fuelReceiptTypeProvider     = Provider<FuelReceiptType>(...);
final serviceReceiptTypeProvider  = Provider<ServiceReceiptType>(...);
final scanProfilesProvider        = StreamProvider.family<List<ScanProfile>, String>(...);
final keepReceiptProvider         = NotifierProvider<KeepReceiptNotifier, bool>(...); // synced 'docScan.keepReceipt'
```

#### 6.10.7 Gas log changes

- `GasLog` gains `final NoteAttachments attachments` (default empty), in
  `copyWith` and equality.
- `LocalGasLogRepository` projects `note.effectiveAttachments` on read and
  passes `attachments` on create/update. `IGasLogRepository` signatures do
  not change. `GasLogApiRepository` ignores attachments.
- The gas log save flow gains pending picks and the persist / merge /
  delete-after-write sequence of `mutate_service_record_state.dart`.

#### 6.10.8 Class diagram

```mermaid
classDiagram
  direction LR
  class DocumentType~D~ {
    <<interface>>
    +id String
    +pagePlan PagePlan
    +sensitiveImages bool
    +aiPolicy DocAiPolicy
    +readers(ctx) List~DocReader~
    +check(D) CheckResult
    +merge(D, D) D
  }
  class DocReader~D~ {
    <<interface>>
    +kind ReaderKind
    +read(ScanInput, ReadContext) D?
  }
  class DocDraft {
    <<interface>>
    +source DraftSource
    +rawText String?
  }
  class ScanPipeline {
    <<interface>>
    +run(DocumentType, ScanInput) ScanOutcome
  }
  class ScanOutcome~D~ {
    <<sealed>>
  }
  ScanOutcome <|-- ScanChecked
  ScanOutcome <|-- ScanUnchecked
  ScanOutcome <|-- ScanEmpty
  ScanPipeline ..> DocumentType
  ScanPipeline ..> ReadContext
  ScanPipeline ..> ScanOutcome
  DocumentType o-- PagePlan
  DocumentType o-- DocReader
  DocReader ..> DocDraft

  DocumentType <|.. FuelReceiptType
  DocumentType <|.. ServiceReceiptType
  DocumentType <|.. DriverLicenceType
  DocDraft <|.. FuelReceiptDraft
  DocDraft <|.. ReceiptDraft
  DocDraft <|.. LicenceDraft

  DocReader <|.. ProfileFuelReader
  DocReader <|.. GeneralFuelParserReader
  DocReader <|.. LlmFuelReader
  DocReader <|.. ExtractorReader
  ExtractorReader o-- ReceiptExtractor
  ReceiptExtractor <|.. OnDeviceOcrExtractor
  ReceiptExtractor <|.. LlmReceiptExtractor
  ReceiptExtractor <|.. ApiLlmExtractor

  ProfileFuelReader ..> ProfileMatcher
  ProfileFuelReader ..> ProfileParser
  ProfileParser ..> ValueExtractors
  ProfileMatcher ..> ScanProfile
  ProfileLearner ..> ScanProfile
  ScanProfile o-- FieldRule
  ScanProfileRepository ..> ScanProfile
  ProfileUsageStore ..> ProfileUsage
  ReadContext o-- OcrText
  TextRecognizer ..> OcrText
  LlmFuelReader ..> LlmClient
  LlmReceiptExtractor ..> LlmClient
```

## 7. How health card and passport will fit (not built)

- **Health card:** `PagePlan(1..2, [front, back])`, sensitive, `never`.
  Readers: barcode (if the spike finds one), then on-device text rules.
- **Passport:** `PagePlan(1..1, [data page])`, sensitive, `never`. Readers:
  an MRZ reader with ICAO check digits as its `check`.
- Neither needs profiles. Their formats are fixed, so their rules are code,
  with check digits as the self-check, just as receipts use arithmetic.

## 8. Testing

- **Unit tests:**
  - `PagePlan.assign` (including the licence's four cases)
  - pipeline order, best-partial merge, and AI policy (`never` builds no AI
    reader; a sensitive input is refused even if mis-wired)
  - `fuelChecks` (tolerances, cents per litre)
  - matcher (keywords, tie-break)
  - parser (each value type, same/next line)
  - learning (draft → trusted, rule dropping, demotion after 3 failures,
    `gradeMap`/`stationId` updates)
  - profile JSON round trip and LRU cap
  - SyncableSettings round trip for both new keys
  - `applyFuelDraft` (fill-only-empty, unit conversion, station matching)
- **Fixtures:** synthetic OCR texts written for tests, styled after
  Costco-like and Petro-Canada-like receipts. No real receipts or user data
  in the repo.
- **Widget tests:**
  - gas log scan card and sheet
  - Keep receipt on/off (attachment saved or not)
  - consent retry via the shared helper
  - Scan profiles screen (list, delete, undo)
- **Repository:** gas log attachments round trip (local); updating a log
  without attachments leaves the column untouched.
- **Regression:** every existing `receipt_scan`, service-record scan and
  licence test passes after the move. Only paths change.

## 9. Calls I made (owner may override)

1. Fuel AI fallback only in **provider** mode; in cloudAi mode fuel uses
   profiles only (the server endpoint is service-shaped).
2. *(Owner decided 1a.)* The total price stored is the amount paid;
   discounts go into the comment.
3. One LLM purpose (`receipts`) for both receipt types.
4. Draft profiles are cross-checked by AI until trusted; trusted ones skip
   AI; three failures demote.
5. Profiles cap at 50, LRU. No receipt values stored in profiles.
6. Keep receipt defaults to on and remembers the last choice, synced.
7. Extraction mode stays per device, as today.
8. Untouched defaults (date, grade, auto total) count as empty on a new
   log; nothing counts as empty on edit.
9. A visible optional Receipt # field is added, which fixes the dropped
   value on edit.
10. Profile usage counters are per device; only definitions sync.
11. Trust comes only from Save-replay (plus agreement with the AI in
    provider mode, or two matches otherwise); during the draft stage the AI
    result fills the form.
12. A receipt in a different currency is flagged, never converted.
13. A station is never created automatically. An unmatched station is named
   in the snackbar for the user to pick or add.

## 9a. Owner decisions (2026-11-27)

- Approach A.
- ID documents never go to AI until a self-hosted LLM exists.
- On-device reading comes first.
- A Keep receipt switch decides whether the image is saved.
- 1a: store the amount paid; discounts go in the comment.
- 2a: the phone learns a store from the user's save, without AI.

## 10. Left to the builder

File-level layout inside `doc_scan/`; widget styling within the platform
rules; the exact fuel AI prompt wording; localisation keys (en + zh); help
entries.

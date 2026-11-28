# Document Scan Module (doc_scan) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reshape `lib/features/receipt_scan/` into `lib/features/doc_scan/`: one `DocumentType` interface and one pipeline. Move the service receipt and the licence onto it unchanged, and add a fuel receipt scan, with learned store profiles and a Keep receipt switch, to the gas log form.

**Architecture:** A pure domain core (`DocumentType`, `DocReader`, `PagePlan`, `ScanPipeline`) runs ordered readers and checks each draft.
- The service receipt wraps today's extractors in a single `ExtractorReader`.
- The fuel receipt chains three readers: the profile reader, then the general OCR parser, then the LLM.
- Store profiles are data only (literal labels plus fixed `ValueExtractors`). Their definitions sync through SyncableSettings (`docScan.profiles`); usage counters stay per device in prefs.
- The gas log gains the service-record attachment projection and save flow.

**Tech Stack:** Flutter, Riverpod (`Notifier`/`Provider`), Drift notes, SharedPreferences + SyncableSettings, ML Kit text recognition, `LlmClient` (#97), flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-27-doc-scan-module-design.md`. It was approved on 2026-11-27 in commits 5c3ae5b and e6a61d0. §6.10 holds the binding signatures. Read §6.3–§6.7 and §6.10 before any task.

## Global Constraints

- No `lib/features/receipt_scan/` or `test/features/receipt_scan/` directory remains. Names are moved, never duplicated (§6.1).
- `applyDraft`, `ScanFormValues`, `reconcileLineItem` and every `ReceiptExtractor` implementation keep their signatures (§6.10.5).
- Existing service receipt, service-record scan and licence tests pass with **only import paths changed** (G3, G4, §8). The one exception is `licence_scan_mapping_test.dart`, which is re-expressed against `PagePlan` with identical expectations (§6.9).
- ID document types: `aiPolicy: DocAiPolicy.never`, `sensitiveImages: true`. No AI reader is ever invoked for them (§6.4).
- Profiles hold **no receipt values**, only labels, keywords and the owner's mappings. No regex or code from a profile is ever executed. `ValueExtractors` is the only code that turns text into values (§4, §6.10.3).
- SyncableSettings keys: `docScan.profiles` (JSON string, definitions only) and `docScan.keepReceipt` (bool, default `true`). A usage-counter change never writes `docScan.profiles` (§6.6).
- Profile cap: 50. The least recently used (`ProfileUsage.lastUsed`, null oldest) is evicted.
- Fuel check tolerance:
  - `volume × unitPrice ≈ subtotal` (or `total` when there is no subtotal) within `max(0.02, 0.005 × target)`.
  - With discounts, `subtotal − Σdiscounts ≈ total` within `0.02`.
  - If the check passes only with `unitPrice / 100`, it is accepted that way and `usedCents = true`.
- Three consecutive failed checks demote a trusted profile to draft.
- LLM purpose `'receipts'` for both receipt types.
- Fuel AI runs only in `provider` mode. In `cloudAi`, fuel uses profiles only (§9.1).
- Every scan fills the form for review, filling only empty fields. A station is never auto-created (§9.13). Currency is never converted (§9.12).
- Gas log attachments are written only in `local`/`cloudStorage`. The Keep receipt switch is hidden in `cloudApi`.
- Fixtures are synthetic OCR texts only. No real receipts or user data in the repo (§8).
- UI rules from CLAUDE.md:
  - `HmmIconButton` with a localized tooltip; no raw `IconButton`.
  - A new screen gets a `HelpId`, a help registry case and a `HelpButton`.
  - Data-hiding actions use `showUndoableAction`.
  - Branch on `Theme.of(context).platform` for Cupertino vs Material.
  - en + zh ARB keys, then run `flutter gen-l10n`.
- Repo rules:
  - Format only the files you touched (`dart format <file>`), never a directory.
  - Never stage `CLAUDE.md` or `docs/superpowers/specs/2026-11-23-smart-reminder-design.md`.
  - Never amend.
  - Every commit ends with:
    ```
    Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
    Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN
    ```
- The whole suite (`flutter test`) and `flutter analyze` are clean at the end of every task.

## Plan rulings on the spec (binding for executors)

- **R1. `DocDraft.draftSource`, not `source`.** `ReceiptDraft` already has `final ReceiptExtractorMode source`, and five existing tests assert it. `DocDraft` therefore exposes `DraftSource get draftSource`. Everything else in §6.10.1 is as written.
- **R2. `ReceiptInput` becomes `ScanInput`, with `typedef ReceiptInput = ScanInput;`.** The typedef sits in `scan_input.dart` so extractor signatures and existing tests compile unchanged.
- **R3. `ScanOutcome` subclasses also carry `final OcrText? ocr`.** This is the memoised recognition from the scan, which save-time learning needs without a second OCR pass (invariant 6).
- **R4. `FuelReceiptDraft` also carries `final AiProfileBlock? aiProfile`.** `LlmFuelReader` puts the response's profile block there.
- **R5. `FuelApplyContext.fuelUnit` is `FuelUnit` and `currency` is `CurrencyCode`.** Both come from `lib/features/settings/domain/gas_log_units.dart`; the spec's `VolumeUnitSetting` does not exist.
- **R6. Provider mode with a matched draft profile.** `ProfileFuelReader` returns null, so the AI runs and fills the form. The comparison and the field-by-field rule update happen in `FuelLearningService.afterScan` (Task 10). This keeps pipeline invariant 1 intact.
- **R7. Trust rule.** `afterSave` promotes to trusted iff `replayMatched && (aiAgreed || usage.replayMatches >= 1)`. That means AI agreement on this scan, or a second Save-replay match on a separate scan.
- **R8. `runScanWithConsent` returns `ScanAttempt<D>?`.** This is the spec's `ScanResultOrMessage`. It is a sealed class: `ScanAttemptOutcome(ScanOutcome<D>)` or `ScanAttemptMessage(String)`. `ReceiptExtractionException` maps to its message, matching today's `scanReceipt`.
- **R9. `ProfiledDocumentType` and `ScanProfile` are declared in Task 6.** Until then, Task 3's pipeline sets `profile: null` and types its profile and usage inputs loosely. Task 6 tightens them and makes the pipeline ask `type is ProfiledDocumentType`.

## Review Focus

1. **An unmatched station is never auto-created.** `CreateGasLogState` and `UpdateGasLogState` call `getOrCreateStation` whenever `stationName` is set without `stationId`. So a scan that only read a name must leave the station empty: no `stationName` is sent on save. Pinned in Task 11 and Task 13.
2. **Editing an existing log loses nothing.** The stored `receiptNumber`, the attachments, and any attachment entries a newer build wrote all survive an edit. Pinned in Task 12.
3. **A PDF, or an image with no text, in onDevice mode or with a profile.** OCR returns null, the profile and parser readers return null, the outcome is `ScanEmpty`, the user gets a message, nothing crashes, and learning is skipped. Pinned in Tasks 9 and 10.
4. **Unit mismatches.**
   - A ¢/L receipt with no subtotal line passes the check using `total`.
   - A litre receipt on a gallon-setting form is converted. The volume converts litres to gallons, and the unit price converts the per-litre price to a per-gallon price, not the reverse.
   - Pinned in Tasks 5 and 11.
5. **Scanning a second receipt into the same form.** The first pending receipt pick is replaced, not kept alongside. Turning Keep receipt off after a scan drops the pick at save. Pinned in Task 13.

---

## File Structure

```
lib/features/doc_scan/
  domain/
    doc_ai_policy.dart          DocAiPolicy, ReaderKind, DraftSource
    scan_input.dart             ScanInput (+ typedef ReceiptInput)
    page_plan.dart              PagePlan, AssignedPages
    document_type.dart          DocDraft, CheckResult, DocReader, DocumentType (+ ProfiledDocumentType, Task 6)
    read_context.dart           ReadContext
    scan_outcome.dart           ScanOutcome, ScanChecked, ScanUnchecked, ScanEmpty
    scan_pipeline.dart          ScanPipeline + DefaultScanPipeline
    ocr_text.dart               OcrText, TextRecognizer (interface)
    receipts/service/           receipt_draft.dart, receipt_extractor.dart, apply_draft.dart,
                                reconcile_line_items.dart (moved), service_receipt_type.dart
    receipts/fuel/              fuel_receipt_draft.dart, fuel_checks.dart, fuel_receipt_type.dart,
                                apply_fuel_draft.dart, fuel_saved_values.dart
    profiles/                   scan_profile.dart, value_extractors.dart, profile_matcher.dart,
                                profile_parser.dart, profile_learner.dart, ai_profile_block.dart
    ids/                        driver_licence_type.dart
  data/
    mlkit_text_recognizer.dart  TextRecognizer impl (code moved out of OnDeviceOcrExtractor)
    on_device_ocr_extractor.dart, receipt_text_parser.dart, api_llm_extractor.dart,
    llm_receipt_extractor.dart, receipt_llm_schema.dart (moved)
    extractor_reader.dart
    fuel/                       general_fuel_parser_reader.dart, profile_fuel_reader.dart,
                                llm_fuel_reader.dart, fuel_llm_schema.dart
    prefs_scan_profile_repository.dart, prefs_profile_usage_store.dart
    fuel_learning_service.dart
  providers/                    receipt_extractor_providers.dart (moved), doc_scan_providers.dart,
                                keep_receipt_provider.dart
  presentation/                 receipt_extraction_settings_section.dart (moved),
                                scan_receipt_flow.dart (moved), run_scan_with_consent.dart,
                                scan_source_sheet.dart, scan_profiles_screen.dart
test/features/doc_scan/         mirrors the above; fixtures/fuel_ocr_fixtures.dart
```

Gas log changes:
- Entity and repository: `gas_log.dart`, `local_gas_log_repository.dart`.
- New save flow: `states/save_gas_log_state.dart`.
- Form: `gas_log_form_screen.dart`.

Licence: `licence_scan_mapping.dart` is deleted and `driver_licence_screen.dart` uses `DriverLicenceType().pagePlan`.

---

### Task 1: Move `receipt_scan` to `doc_scan` (paths only)

**Files:**
- Move (git mv): every file under `lib/features/receipt_scan/` to the matching place in the File Structure above.
  - `domain/*.dart` goes to `doc_scan/domain/receipts/service/`.
  - `data`, `providers` and `presentation` go to the same folder names under `doc_scan/`.
- Move tests: `test/features/receipt_scan/**` to `test/features/doc_scan/**`, mirroring the lib paths.
- Modify imports in:
  - `lib/core/settings/app_settings.dart`
  - `lib/core/settings/settings_controller.dart`
  - `lib/core/settings/settings_migration.dart`
  - `lib/features/automobile_records/presentation/screens/service_record_form_screen.dart`
  - `lib/features/settings/presentation/screens/settings_screen.dart`
  - `test/core/settings/app_settings_test.dart`
  - `test/features/automobile_records/service_record_form_receipt_scan_test.dart`
- CLAUDE.md mentions `receipt_scan/`. **Do not edit or stage it.** Tell the controller so the owner can update it.

**Interfaces:**
- Produces: the same public names at new paths (`ReceiptDraft`, `ReceiptInput`, `ReceiptExtractor`, `ReceiptExtractorMode`, `applyDraft`, `scanReceipt`, `receiptExtractorProvider`, `receiptExtractorModeProvider`, `receiptPdfSupported`, …).

- [ ] **Step 1: Record the pre-move count** with `flutter test 2>&1 | tail -1`. Then move the files with `git mv` and fix relative imports. Each moved file in `receipts/service/` is two levels deeper, so its `../../../` imports gain `../../`.
- [ ] **Step 2: Confirm nothing references the old path.**
  Run: `grep -rn "receipt_scan" lib test`
  Expected: no output.
- [ ] **Step 3: Analyze and run the suite.**
  Run: `flutter analyze && flutter test`
  Expected: no issues; all tests pass, with the same count as Step 1.
- [ ] **Step 4: Commit** with message `refactor(doc_scan): move receipt_scan to doc_scan (paths only)`.

---

### Task 2: Core domain contracts, text recognition, licence page plan

**Files:**
- Create:
  - `lib/features/doc_scan/domain/doc_ai_policy.dart`
  - `lib/features/doc_scan/domain/scan_input.dart`
  - `lib/features/doc_scan/domain/page_plan.dart`
  - `lib/features/doc_scan/domain/document_type.dart`
  - `lib/features/doc_scan/domain/read_context.dart`
  - `lib/features/doc_scan/domain/ocr_text.dart`
  - `lib/features/doc_scan/domain/ids/driver_licence_type.dart`
  - `lib/features/doc_scan/data/mlkit_text_recognizer.dart`
- Modify:
  - `domain/receipts/service/receipt_draft.dart`: remove the `ReceiptInput` class. `ReceiptDraft implements DocDraft`.
  - `data/on_device_ocr_extractor.dart`: the default `RecognizeText` delegates to the ML Kit code now in `MlKitTextRecognizer`; behaviour is unchanged, including the exception messages.
  - `lib/features/driver_licence/presentation/screens/driver_licence_screen.dart:100`.
- Delete: `lib/features/driver_licence/domain/licence_scan_mapping.dart`.
- Test:
  - `test/features/doc_scan/domain/page_plan_test.dart`
  - `test/features/doc_scan/domain/ocr_text_test.dart`
  - `test/features/doc_scan/domain/receipt_draft_doc_draft_test.dart`
  - `test/features/driver_licence/licence_scan_mapping_test.dart`: rewrite against `PagePlan`.

**Interfaces:**
- Produces: exactly the §6.10.1 declarations, with rulings R1 and R2 applied:
  - `DocAiPolicy`, `ReaderKind`, `DraftSource`
  - `ScanInput`, `typedef ReceiptInput = ScanInput`
  - `PagePlan`, `AssignedPages`
  - `DocDraft { DraftSource get draftSource; String? get rawText; bool get isEmpty; }`
  - `CheckResult`, `DocReader<D>`, `DocumentType<D>`
- `ReadContext({required ReceiptExtractorMode mode, required Future<OcrText?> Function() ocr, List<Object> profiles = const [], Map<String, Object> usage = const {}})`:
  - Task 6 retypes the profile and usage fields to `List<ScanProfile>` / `Map<String, ProfileUsage>`.
  - `aiAllowedByMode` is true for `provider`, true for `cloudAi`, and false for `onDevice`.
  - The fuel type decides `cloudAi` itself, by returning no AI reader (§6.3).
  - `OcrText? get cachedOcr` returns the memoised value without triggering recognition. Task 3 adds the memoising factory.
- `OcrText(List<String> lines)`:
  - `normalized`: each line upper-cased, inner whitespace collapsed to one space, trimmed, empty lines dropped, joined with `\n`.
  - `factory OcrText.fromRaw(String text)` splits on `\n`.
- `abstract interface class TextRecognizer { Future<OcrText?> recognize(ScanInput input); }`
- `MlKitTextRecognizer implements TextRecognizer`:
  - Null for a PDF, and null for blank text.
  - Uses today's temp-file + ML Kit code, which moves here from `OnDeviceOcrExtractor._mlkitRecognize`.
  - It also exposes `static Future<String> recognizeRaw(Uint8List)`, which `OnDeviceOcrExtractor` uses as its default.
- `ReceiptDraft.draftSource` maps `source`: `onDevice → onDeviceParser`, `provider → provider`, `cloudAi → cloudAi`.
- `ReceiptDraft.isEmpty`: true when every scalar is null and `items` is empty.
- `LicenceDraft implements DocDraft`:
  - `draftSource = DraftSource.machineReadable`
  - `rawText = null`
  - `isEmpty = true`
- `DriverLicenceType implements DocumentType<LicenceDraft>`:
  - `id 'driverLicence'`
  - `PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front','back'])`
  - `sensitiveImages true`, `aiPolicy never`
  - `readers → const []`
  - `check → CheckResult.passed()`
  - `merge → primary`

- [ ] **Step 1: Write the failing tests.**

```dart
// page_plan_test.dart — PickedImageBytes built like licence_scan_mapping_test's `page(n)` helper
test('licence plan: nothing scanned', () {
  final r = DriverLicenceType().pagePlan.assign(const []);
  expect(r.at(0), isNull); expect(r.at(1), isNull); expect(r.ignoredCount, 0);
});
test('unbounded plan keeps every page', () {
  final r = const PagePlan(minPages: 1).assign([p1, p2, page(3)]);
  expect(r.pages.length, 3); expect(r.ignoredCount, 0);
});
test('fuel-shaped plan keeps one', () {
  expect(const PagePlan(minPages: 1, maxPages: 1).assign([p1, p2]).ignoredCount, 1);
});

// ocr_text_test.dart
test('normalized upper-cases, collapses spaces, drops blank lines', () {
  expect(OcrText.fromRaw('Costco  Wholesale\n\n  pump 4 ').normalized, 'COSTCO WHOLESALE\nPUMP 4');
});

// receipt_draft_doc_draft_test.dart
test('draftSource follows the extractor mode', () { /* onDevice→onDeviceParser, provider→provider, cloudAi→cloudAi */ });
test('isEmpty only when nothing was found', () { /* all-null draft true; shopName set false */ });
test('ScanInput.isPdf and the ReceiptInput typedef', () {
  final ReceiptInput i = ScanInput(bytes: Uint8List(0), contentType: 'application/pdf');
  expect(i.isPdf, isTrue); expect(i.sensitive, isFalse);
});
```

`licence_scan_mapping_test.dart` keeps its four cases with the same expectations:
- `front` becomes `at(0)`
- `back` becomes `at(1)`
- `ignoredPageCount` becomes `ignoredCount`

The input is `DriverLicenceType().pagePlan.assign(...)`.

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain test/features/driver_licence/licence_scan_mapping_test.dart`
  Expected: FAIL. The compile errors name `PagePlan`, `OcrText`, `DriverLicenceType` and `draftSource`.
- [ ] **Step 3: Implement the files listed above.**
  - Point `driver_licence_screen.dart` at `DriverLicenceType().pagePlan.assign(...)`.
  - Keep the order of `_scan()` exactly: unlock, scan, assign, the cancelled check, the ignored-pages snackbar (§6.9).
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: all pass; no issues.
- [ ] **Step 5: Commit** with message `feat(doc_scan): core document contracts, text recognition, licence page plan`.

---

### Task 3: Scan pipeline and its invariants

**Files:**
- Create:
  - `lib/features/doc_scan/domain/scan_outcome.dart`
  - `lib/features/doc_scan/domain/scan_pipeline.dart`
- Modify: `lib/features/doc_scan/domain/read_context.dart`, to add `ReadContext.memoised(...)`, which wraps a recognizer call so it runs once.
- Test:
  - `test/features/doc_scan/domain/scan_pipeline_test.dart`
  - `test/features/doc_scan/domain/id_ai_guard_test.dart`

**Interfaces:**
- Consumes (Task 2): `DocumentType`, `DocReader`, `DocDraft`, `CheckResult`, `ReaderKind`, `DocAiPolicy`, `ScanInput`, `TextRecognizer`, `OcrText`, `ReadContext`.
- Produces:
  - `sealed class ScanOutcome<D extends DocDraft> { OcrText? get ocr; }` with three cases (R3):
    - `ScanChecked<D>({required D draft, required ReaderKind via, Object? profile, OcrText? ocr})`
    - `ScanUnchecked<D>({required D bestPartial, required List<String> problems, Object? profile, OcrText? ocr})`
    - `ScanEmpty<D>({OcrText? ocr})`
    - Task 6 retypes `profile` to `ScanProfile?` (R9).
  - `abstract interface class ScanPipeline { Future<ScanOutcome<D>> run<D extends DocDraft>(DocumentType<D> type, ScanInput input); }`
  - `DefaultScanPipeline({required TextRecognizer recognizer, required ReceiptExtractorMode Function() mode, Future<List<Object>> Function(String docType)? profiles, Future<Map<String, Object>> Function()? usage})`. Both defaults are empty. Task 6 and Task 8 tighten these.

Algorithm (fixed by invariants 1–6):

```
effectiveInput = type.aiPolicy == never ? input with sensitive: true : input
ctx = ReadContext.memoised(mode(), () => recognizer.recognize(effectiveInput), profiles(type.id), usage())
best = null; problems = []
for r in type.readers(ctx):
  if r.kind == ai and (type.aiPolicy == never or !ctx.aiAllowedByMode): continue
  d = await r.read(effectiveInput, ctx)           // exceptions propagate
  if d == null or d.isEmpty: continue
  c = type.check(d)
  if c.passed: return ScanChecked(draft: best == null ? d : type.merge(d, best), via: r.kind, ocr: ctx.cachedOcr)
  best = best == null ? d : type.merge(best, d); problems = c.problems
return best == null ? ScanEmpty(ocr: ctx.cachedOcr) : ScanUnchecked(bestPartial: best, problems: problems, ocr: ctx.cachedOcr)
```

- [ ] **Step 1: Write the failing tests.** Use a fake `DocumentType<_D>`. Its readers are fakes that record calls and return scripted drafts. Its `check` passes when the draft's `ok` flag is set, and its `merge` fills nulls.

```dart
test('first passing draft wins; later readers never run', ...);             // inv 1: calls == ['a'], via == onDevice
test('readers run in the order readers() returns', ...);                    // inv 1
test('never-policy type skips ai readers even if readers() returns them', ...); // inv 2: ai fake calls == 0
test('never-policy forces input.sensitive true', ...);                       // inv 2: reader saw sensitive == true
test('onDevice mode skips ai readers', ...);                                 // inv 3
test('failing drafts merge into best partial → ScanUnchecked with problems', ...); // inv 4
test('a later passing draft is merged with the earlier partial as fallback', ...); // inv 4
test('all null → ScanEmpty', ...);                                           // inv 4
test('isEmpty drafts count as null', ...);
test('LlmConsentRequired from a reader propagates unchanged', () async {
  await expectLater(pipeline.run(type, input), throwsA(isA<LlmConsentRequired>()));
});                                                                          // inv 5
test('OCR runs once however many readers ask', ...);                         // inv 6: recognizer calls == 1 with 3 readers calling ctx.ocr()
test('outcome carries the cached OCR text', ...);                            // R3
```

In `id_ai_guard_test.dart`:

```dart
test('DriverLicenceType declares never + sensitive', () {
  final t = DriverLicenceType();
  expect(t.aiPolicy, DocAiPolicy.never); expect(t.sensitiveImages, isTrue);
});
test('no engine configuration lets a sensitive request through LlmClient', () async {
  // For each engine fixture used in test/core/llm/llm_client_test.dart (anthropic, openai-compatible,
  // custom; consent granted; a route for 'receipts'): complete(containsSensitive: true)
  // throws LlmSensitiveRefused and the fake transport records zero requests.
});
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain/scan_pipeline_test.dart test/features/doc_scan/domain/id_ai_guard_test.dart`
  Expected: FAIL; `DefaultScanPipeline` is undefined. The LlmClient guard test pins existing behaviour and may already pass. Say so in the report.
- [ ] **Step 3: Implement `scan_outcome.dart`, `scan_pipeline.dart` and `ReadContext.memoised`.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS; no issues.
- [ ] **Step 5: Commit** with message `feat(doc_scan): scan pipeline with ordered readers, checks and AI policy guards`.

---

### Task 4: Service receipt on the pipeline, and the shared consent helper

**Files:**
- Create:
  - `lib/features/doc_scan/data/extractor_reader.dart`
  - `lib/features/doc_scan/domain/receipts/service/service_receipt_type.dart`
  - `lib/features/doc_scan/presentation/run_scan_with_consent.dart`
  - `lib/features/doc_scan/presentation/scan_source_sheet.dart`
  - `lib/features/doc_scan/providers/doc_scan_providers.dart`
- Modify: `lib/features/automobile_records/presentation/screens/service_record_form_screen.dart`, lines 412–546 (`_showScanSheet`, `_scanReceipt`, `_runScan`, `_ScanSource`).
- Test:
  - `test/features/doc_scan/domain/service_receipt_type_test.dart`
  - `test/features/doc_scan/presentation/run_scan_with_consent_test.dart`
  - Existing: `test/features/automobile_records/service_record_form_receipt_scan_test.dart`, which must pass unmodified apart from Task 1's paths.

**Interfaces:**
- Consumes: `ScanPipeline`, `DefaultScanPipeline` (Task 3), `receiptExtractorProvider`, `receiptExtractorModeProvider` (moved).
- Produces:
  - `ExtractorReader(ReceiptExtractor extractor, ReaderKind kind)`. `read` returns `extractor.extract(input)`, or null when the draft `isEmpty`, and lets exceptions propagate.
  - `ServiceReceiptType(ReceiptExtractor extractor, ReceiptExtractorMode mode)`:
    - `id 'serviceReceipt'`, `PagePlan(minPages: 1)`, `sensitiveImages false`, `aiPolicy allowed`.
    - `readers → [ExtractorReader(extractor, mode == onDevice ? ReaderKind.onDevice : ReaderKind.ai)]`.
    - `check → passed`; `merge → primary`.
  - `sealed class ScanAttempt<D extends DocDraft>`, with `ScanAttemptOutcome<D>(ScanOutcome<D> outcome)` and `ScanAttemptMessage<D>(String message)` (R8).
  - `Future<ScanAttempt<D>?> runScanWithConsent<D extends DocDraft>(BuildContext context, WidgetRef ref, Future<ScanOutcome<D>> Function() run, {String purpose = 'receipts'})`, behaving as follows:
    - On `LlmConsentRequired`: `selectEngine(ref.read(llmEngineSettingsProvider), purpose: purpose)`, then `showLlmConsentSheet`, then retry once. Return null on decline, on a null engine, on a second `LlmConsentRequired`, or when unmounted.
    - Any other `LlmException e` → `ScanAttemptMessage(llmErrorMessage(e, l))`.
    - `ReceiptExtractionException e` → `ScanAttemptMessage(e.message)`.
    - Any other error → `ScanAttemptMessage('Could not scan the receipt: $e')`.
    - `mounted` is checked after every await.
  - `enum ScanSource { camera, photo, pdf }`. `Future<ScanSource?> showScanSourceSheet(BuildContext context, {required bool pdfEnabled})` is today's sheet, moved verbatim: the same `l.records*` strings and the disabled PDF row with `l.recordsNeedsPdfProvider`.
  - Providers:
    - `textRecognizerProvider = Provider<TextRecognizer>((_) => MlKitTextRecognizer())`
    - `scanPipelineProvider = Provider<ScanPipeline>`, which builds `DefaultScanPipeline` with `mode: () => ref.read(receiptExtractorModeProvider)`.
    - `serviceReceiptTypeProvider = Provider<ServiceReceiptType>`, built from `receiptExtractorProvider` + mode.
- The service form runs `ref.read(scanPipelineProvider).run(ref.read(serviceReceiptTypeProvider), input)` inside `runScanWithConsent`:
  - `ScanChecked` → `applyDraft(_currentValues(), draft)`. `ScanUnchecked` is impossible because the check always passes; treat it like checked.
  - `ScanEmpty` → `'No text found in the image.'`, today's on-device message.
  - The snackbar text and state updates are unchanged.
  - The quirk is kept: the pick is attached before reading and stays attached on failure (§6.8).

- [ ] **Step 1: Write the failing tests.**

```dart
// service_receipt_type_test.dart
test('exactly one reader, kind follows mode', () {
  expect(ServiceReceiptType(fake, ReceiptExtractorMode.onDevice).readers(ctx).single.kind, ReaderKind.onDevice);
  expect(ServiceReceiptType(fake, ReceiptExtractorMode.provider).readers(ctx).single.kind, ReaderKind.ai);
  expect(ServiceReceiptType(fake, ReceiptExtractorMode.cloudAi).readers(ctx).single.kind, ReaderKind.ai);
});
test('pipeline returns the extractor draft unchanged as ScanChecked', ...);  // identical object
test('ReceiptExtractionException propagates from the pipeline', ...);

// run_scan_with_consent_test.dart (pumpWidget harness modelled on service_record_form_receipt_scan_test.dart)
testWidgets('consent required → sheet → accept → retried once → outcome', ...);
testWidgets('consent declined → null, run called once', ...);
testWidgets('other LlmException → ScanAttemptMessage with llmErrorMessage text', ...);
testWidgets('ReceiptExtractionException → ScanAttemptMessage(e.message)', ...);
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain/service_receipt_type_test.dart test/features/doc_scan/presentation/run_scan_with_consent_test.dart`
  Expected: FAIL (undefined names).
- [ ] **Step 3: Implement, then rewire the service form** as described in Interfaces.
- [ ] **Step 4: Run the regression test unmodified, then the suite.**
  Run: `flutter test test/features/automobile_records/service_record_form_receipt_scan_test.dart && flutter test && flutter analyze`
  Expected: PASS; no issues.
- [ ] **Step 5: Commit** with message `feat(doc_scan): service receipt on the scan pipeline; shared consent helper`.

---

### Task 5: Fuel receipt draft and checks

**Files:**
- Create:
  - `lib/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart`
  - `lib/features/doc_scan/domain/receipts/fuel/fuel_checks.dart`
  - `lib/features/doc_scan/domain/profiles/ai_profile_block.dart`
- Test: `test/features/doc_scan/domain/fuel_checks_test.dart`

**Interfaces:**
- Produces:
  - `FuelField`, `VolumeUnit { litre, gallon }`, `FuelDiscount(String label, double amount)`, and `FuelReceiptDraft`, as in §6.10.4 plus R4's `aiProfile` and the field `DraftSource source`.
    - `draftSource` returns `source`.
    - `copyWith` uses `?? this` semantics.
    - `isEmpty` is true when every scalar is null and `discounts` is empty.
  - `FuelReceiptDraft mergeFuel(FuelReceiptDraft primary, FuelReceiptDraft fallback)` fills null scalars of `primary` from `fallback`. `discounts` come from `primary` when it has any, otherwise from `fallback`. `source` comes from `primary`. `profileId` and `aiProfile` come from `primary` when non-null.
  - `AiProfileBlock`:
    - `{String? name; List<String> keywords; Map<FuelField, List<String>> labels; bool priceInCents; List<String> discountLabels;}`
    - `factory AiProfileBlock.fromJson(Map<String, dynamic>?)` is tolerant: null gives an empty block; unknown fields and non-string labels are dropped.
    - `bool get isEmpty` is true when there are no keywords and no labels.
  - `FuelCheck fuelChecks(FuelReceiptDraft d)` returns `FuelCheck { CheckResult result; double? acceptedUnitPrice; bool usedCents; }`.

Problem codes (stable strings):
- `'missingVolume'`, `'missingUnitPrice'`, `'missingAmount'` (both subtotal and total null)
- `'volumeTimesPrice'`
- `'discountsDontAddUp'`

- [ ] **Step 1: Write the failing tests.**

```dart
FuelReceiptDraft d({double? v, double? p, double? sub, double? tot, List<FuelDiscount> disc = const []}) => ...;
test('passes within 0.5 %', () => expect(fuelChecks(d(v: 45.123, p: 1.599, sub: 72.15)).result.passed, isTrue));
test('absolute floor 0.02 for small amounts', () => expect(fuelChecks(d(v: 1.0, p: 1.599, tot: 1.62)).result.passed, isTrue));
test('fails outside tolerance with volumeTimesPrice', () {
  expect(fuelChecks(d(v: 45.123, p: 1.599, sub: 75.00)).result.problems, ['volumeTimesPrice']);
});
test('uses total when no subtotal', () => expect(fuelChecks(d(v: 40, p: 1.5, tot: 60)).result.passed, isTrue));
test('cents per litre with no subtotal: 159.9 accepted as 1.599, usedCents', () {   // Review Focus 4
  final c = fuelChecks(d(v: 45.123, p: 159.9, tot: 72.15));
  expect(c.result.passed, isTrue); expect(c.acceptedUnitPrice, closeTo(1.599, 1e-9)); expect(c.usedCents, isTrue);
});
test('discounts: subtotal − Σ ≈ total within 0.02', () {
  expect(fuelChecks(d(v: 40, p: 1.5, sub: 60, tot: 58.80, disc: [FuelDiscount('Member', 1.20)])).result.passed, isTrue);
  expect(fuelChecks(d(v: 40, p: 1.5, sub: 60, tot: 58.00, disc: [FuelDiscount('Member', 1.20)])).result.problems,
      contains('discountsDontAddUp'));
});
test('missing pieces report codes', () => expect(fuelChecks(d(v: null, p: 1.5, tot: 60)).result.problems, contains('missingVolume')));
test('mergeFuel fills gaps, never overwrites', ...);
test('AiProfileBlock.fromJson drops bad labels, keeps good; null → empty', ...);
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain/fuel_checks_test.dart`
  Expected: FAIL (undefined).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run them to see them pass.** Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): fuel receipt draft and arithmetic checks`.

---

### Task 6: Value extractors, the profile model, the matcher and the parser

**Files:**
- Create:
  - `lib/features/doc_scan/domain/profiles/value_extractors.dart`
  - `lib/features/doc_scan/domain/profiles/scan_profile.dart`
  - `lib/features/doc_scan/domain/profiles/profile_matcher.dart`
  - `lib/features/doc_scan/domain/profiles/profile_parser.dart`
- Modify:
  - `document_type.dart`: add `ProfiledDocumentType`.
  - `read_context.dart`, `scan_outcome.dart` and `scan_pipeline.dart`: tighten to `ScanProfile`/`ProfileUsage` (R9).
- Test:
  - `test/features/doc_scan/fixtures/fuel_ocr_fixtures.dart`
  - `test/features/doc_scan/domain/value_extractors_test.dart`
  - `test/features/doc_scan/domain/scan_profile_test.dart`
  - `test/features/doc_scan/domain/profile_matcher_test.dart`
  - `test/features/doc_scan/domain/profile_parser_test.dart`
  - an added case in `scan_pipeline_test.dart`

**Interfaces:**
- Produces:
  - The §6.10.3 declarations `ValueType`, `RulePosition`, `ProfileStatus`, `ProfileOrigin`, `FieldRule`, `ScanProfile` (with `copyWith` over every field), `ProfileUsage`, `ValueExtractors`, `ProfileMatcher` and `ProfileParser`.
  - `ProfileUsage({int successCount = 0, int failStreak = 0, int replayMatches = 0, DateTime? lastUsed})` with `const ProfileUsage.none()` and `toJson`/`fromJson`.
  - `abstract interface class ProfiledDocumentType<D extends DocDraft> implements DocumentType<D> { ScanProfile? matchedProfile(ReadContext ctx); }`. The pipeline sets the outcome's `profile` from it when `type is ProfiledDocumentType`.
- `ScanProfile.toJson`/`fromJson` keys:
  - `id`, `docType`, `name`, `matchKeywords`, `fields` (map of `FuelField.name` → `{labels, valueType, position}`)
  - `priceInCents`, `currency`, `gradeMap`, `stationId`, `discountLabels`
  - `status`, `origin`
- `fromJson` drops a rule with an unknown field, an unknown value type or empty labels, and never throws on a bad rule. A missing or unknown `status` means `draft`.

`ValueExtractors.extract(ValueType, String line)` returns the **first** match on the line, except `money`, which returns the **last**. Numbers accept `,` as a thousands separator.

| type | accepts | returns |
|---|---|---|
| money | optional `$`, optional leading `-`/`−`, digits `.` exactly 2 digits | `double` (negative kept) |
| volume | digits `.` 2–3 digits, optionally followed by `L`, `LITRE(S)`, `G`, `GAL` | `double` |
| unitPrice | digits `.` 3 digits; or digits `.` 1 digit followed by `¢`/`C/L`/`¢/L` | `double` raw (cents not divided) |
| date | `yyyy-MM-dd`, `yyyy/MM/dd`, `MM/dd/yyyy`, `MM/dd/yy`, `dd-MMM-yyyy`, `MMM dd, yyyy` (English abbrevs). For `a/b/yyyy`, MM/dd unless the first number > 12. An optional `HH:mm` on the same line is included | `DateTime` |
| text | the line with the matched label text removed, trimmed; null if empty | `String` |
| integer | first run of ≥ 3 digits | `String` (leading zeros kept) |

Because `text` needs the label, the signature is `extract(ValueType type, String line, {String? label})`. The `label` argument is used only by `text`.

- `ProfileMatcher.match`:
  - Keywords are matched against `OcrText.normalized` after upper-casing each keyword.
  - Score = the count of distinct keywords found. A score of 0 means no match.
  - The highest score wins. Ties go to the latest `usage[id]?.lastUsed`; null counts as oldest, and any remaining tie goes to list order.
- `ProfileParser.parse(text, profile)`. For each rule:
  - Find the first line of `text.lines` whose upper case contains any label's upper case.
  - Then extract from that line. If the value is null, or `position == nextLine`, try the next line.
  - Discounts: each line containing a `discountLabels` entry yields `FuelDiscount(line label, money.abs())`.
  - `priceInCents` divides `unitPrice` by 100.
  - The grade maps through `gradeMap` when a key matches, case-insensitively.
  - `currency` comes from the profile.
  - Volume unit: `gallon` when the volume line contains `GAL` or a trailing `G`, otherwise `litre`.
  - Returns null when no rule produced a value; otherwise `source: DraftSource.profile, profileId: profile.id, rawText: text.lines.join('\n')`.

Fixtures (synthetic, no real data) live in `fuel_ocr_fixtures.dart` as `OcrText` constants:
- `costcoLike`: header `COSTCO WHOLESALE` / `GAS STATION #123`, a date line, `PUMP 04 REGULAR`, `45.123 L @ 1.599 /L`, `FUEL 72.15`, `MEMBER DISCOUNT -1.20`, `TOTAL 70.95`, `INVOICE 000456`.
- `petroLike`: header `PETRO-CANADA` / `1234 MAIN ST`, `GAS REG`, `VOLUME 40.000 L`, `PRICE 159.9 ¢/L`, `TOTAL $63.96`, `AUTH # 778899`.
- `noHeader`: number-only lines.
- `costcoLikeProfile`, `petroLikeProfile`: matching `ScanProfile`s. `petroLikeProfile` has `priceInCents: true` and `gradeMap {'REG': 'Regular'}`.

- [ ] **Step 1: Write the failing tests.**

```dart
// value_extractors_test.dart — one test per row of the table, plus:
test('money returns the last amount and keeps the sign', () => expect(ValueExtractors.extract(ValueType.money, 'MEMBER DISCOUNT −1.20'), -1.20));
test('money with thousands separator', () => expect(ValueExtractors.extract(ValueType.money, 'TOTAL \$1,234.56'), 1234.56));
test('unitPrice cents raw', () => expect(ValueExtractors.extract(ValueType.unitPrice, 'PRICE 159.9 ¢/L'), 159.9));
test('date dd/mm when first > 12', () => expect(ValueExtractors.extract(ValueType.date, '25/11/2026'), DateTime(2026, 11, 25)));
test('integer keeps leading zeros', () => expect(ValueExtractors.extract(ValueType.integer, 'INVOICE 000456'), '000456'));

// scan_profile_test.dart
test('JSON round trip', ...);
test('fromJson drops a malformed rule and never throws', ...);
test('toJson holds no receipt values', () {
  // serialize costcoLikeProfile; none of '72.15','70.95','45.123','000456' appear
});

// profile_matcher_test.dart
test('matches on any keyword', ...);
test('most keywords wins', ...);
test('tie goes to most recently used', ...);
test('no keyword → null', ...);

// profile_parser_test.dart
test('costcoLike parses volume, price, subtotal, total, discount, grade, receipt #', () {
  final d = ProfileParser().parse(costcoLike, costcoLikeProfile)!;
  expect(d.volume, 45.123); expect(d.unitPrice, 1.599); expect(d.subtotal, 72.15); expect(d.total, 70.95);
  expect(d.discounts.single.amount, 1.20); expect(d.receiptNumber, '000456');
  expect(d.draftSource, DraftSource.profile); expect(fuelChecks(d).result.passed, isTrue);
});
test('petroLike with priceInCents divides by 100 and maps REG → Regular', ...);
test('nextLine rule reads the line below', ...);
test('no rule hits → null', ...);

// scan_pipeline_test.dart (added)
test('ProfiledDocumentType puts matchedProfile on the outcome', ...);
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain`
  Expected: FAIL for the new files.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): store profile model, value extractors, matcher and parser`.

---

### Task 7: Profile learner

**Files:**
- Create:
  - `lib/features/doc_scan/domain/profiles/profile_learner.dart`
  - `lib/features/doc_scan/domain/receipts/fuel/fuel_saved_values.dart`
- Test: `test/features/doc_scan/domain/profile_learner_test.dart`

**Interfaces:**
- Consumes: `ScanProfile`, `FieldRule`, `ProfileParser`, `ValueExtractors` (Task 6); `AiProfileBlock`, `FuelField` (Task 5).
- Produces:
  - `FuelSavedValues { Map<FuelField, Object?> values; String? stationId; String grade; }`.
    - Values are in the receipt's units: volume as printed (L or gal), unit price per that unit in currency (not cents), money as `double`, date as `DateTime`, and text/receipt number as `String`.
  - `ProfileUpdate { ScanProfile profile; bool definitionChanged; bool replayMatched; }`.
  - `bool fuelValuesAgree(FuelField f, Object? a, Object? b)`, shared with Task 10:
    - tolerance 0.005 for money and unit price
    - tolerance 0.01 for volume
    - text and integer compare upper-case trimmed
    - dates compare by day
  - `ProfileLearner({String Function()? newId})`, defaulting to `generateUuid`, with four methods:
    - **`fromAi(OcrText text, AiProfileBlock block) → ScanProfile`**: `status draft`, `origin ai`, `docType 'fuelReceipt'`.
      - `name` is `block.name`, else the first non-numeric line.
      - Each label list becomes a `FieldRule` with `position sameLine` and the value type from the field:
        - volume → volume
        - unitPrice → unitPrice
        - subtotal, total → money
        - date → date
        - stationName, stationAddress, grade → text
        - receiptNumber → integer
      - Keywords, `priceInCents` and `discountLabels` come from the block.
    - **`fromSave(OcrText text, FuelSavedValues saved) → ScanProfile?`**: on-device learning (spec §6.6 step 4).
      - For each non-null saved value, render the variants:
        - volume: 3 and 2 decimals
        - unitPrice: 3 decimals, and ×100 with 1 decimal (cents)
        - money: 2 decimals, with and without `$`
        - date: `yyyy-MM-dd`, `yyyy/MM/dd`, `MM/dd/yyyy`, `MM/dd/yy`
        - text/integer: as-is, upper case
      - Find the lines containing any variant. Learn the field only when **exactly one** line matches.
      - The label is the line's words that contain no digit, minus the tokens `$ ¢ L / @`. When there are none, use the previous line's words.
      - A cents match sets `priceInCents`.
      - Keywords are the first ≤ 2 lines (from the top) that contain no digit, normalized. No such line → return null.
      - With no learned field, return null.
      - The result is `origin device`, `status draft`, with `stationId: saved.stationId`.
    - **`afterSave(profile, text, saved, {required bool aiAgreed, required ProfileUsage usage}) → ProfileUpdate`**:
      - Replay `ProfileParser.parse(text, profile)`.
      - Compare each rule's field with `saved.values[field]` via `fuelValuesAgree`, skipping null saved values.
      - `replayMatched` = every compared rule agreed, and at least one compared.
      - If not matched: drop the disagreeing rules, keep `status`, and set `definitionChanged = true`.
      - If matched and `(aiAgreed || usage.replayMatches >= 1)`: `status trusted` (R7).
      - Also, regardless of the match (step 5):
        - When `saved.grade` differs from the parsed grade, set `gradeMap[printed grade before mapping] = saved.grade`.
        - When `saved.stationId` is non-null and differs, set it.
      - `definitionChanged` is true when anything changed.
    - **`afterFailedCheck(profile, usage) → ProfileUpdate`**: when `profile.status == trusted && usage.failStreak + 1 >= 3`, return `status draft` with `definitionChanged true`. Otherwise return it unchanged with `definitionChanged false`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('fromAi makes a draft ai profile with typed rules', ...);
test('fromSave learns fields whose value is on exactly one line', () {
  final p = learner.fromSave(costcoLike, saved(volume: 45.123, unitPrice: 1.599, total: 70.95))!;
  expect(p.origin, ProfileOrigin.device); expect(p.status, ProfileStatus.draft);
  expect(p.matchKeywords, ['COSTCO WHOLESALE']);   // 'GAS STATION #123' has a digit
  expect(p.fields.keys, containsAll([FuelField.volume, FuelField.unitPrice, FuelField.total]));
});
test('fromSave skips a value printed on two lines', ...);
test('fromSave detects cents (159.9 for 1.599) and sets priceInCents', ...);   // petroLike
test('fromSave with no header returns null', () => expect(learner.fromSave(noHeader, saved(volume: 40)), isNull));
test('fromSave profile holds no saved values', ...);                           // toJson contains none of them
test('afterSave: replay match + aiAgreed → trusted', ...);
test('afterSave: replay match, no AI: first (replayMatches 0) stays draft; second (1) → trusted', ...);
test('afterSave: disagreeing rules dropped, still draft', ...);
test('afterSave: grade correction updates gradeMap; station change sets stationId', ...);
test('afterFailedCheck demotes on the third consecutive failure only', ...);   // failStreak 1 → unchanged, 2 → demote
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/doc_scan/domain/profile_learner_test.dart`
  Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run them to see them pass.** Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): profile learning from AI, from save, trust and demotion`.

---

### Task 8: Synced storage — profiles, usage counters, Keep receipt

**Files:**
- Modify:
  - `lib/features/settings/domain/syncable_settings.dart`: fields `String? docScanProfiles` and `bool? docScanKeepReceipt`, wired through the constructor, `toJson`, `fromJson` (tolerant type checks like `aiEngines`) and `copyWith`.
  - `lib/features/settings/data/syncable_settings_repository.dart`: `static const docScanProfilesKey = 'docScan.profiles'` and `static const docScanKeepReceiptKey = 'docScan.keepReceipt'`. Read them from prefs into the bundle and write them back, like `aiEngines` (lines 58, 168, 214).
- Create:
  - `lib/features/doc_scan/data/prefs_scan_profile_repository.dart`
  - `lib/features/doc_scan/data/prefs_profile_usage_store.dart`
  - `lib/features/doc_scan/providers/keep_receipt_provider.dart`
- Modify: `lib/features/doc_scan/providers/doc_scan_providers.dart`.
- Test:
  - `test/features/settings/syncable_settings_doc_scan_test.dart`
  - `test/features/doc_scan/data/prefs_scan_profile_repository_test.dart`
  - `test/features/doc_scan/data/prefs_profile_usage_store_test.dart`
  - `test/features/doc_scan/providers/keep_receipt_provider_test.dart`

**Interfaces:**
- Consumes: `ScanProfile`, `ProfileUsage` (Task 6).
- Produces:
  - `PrefsScanProfileRepository({required SharedPreferences prefs, required ProfileUsageStore usage, required Future<void> Function() bumpLastModified, required Stream<void> changes})`, implementing `ScanProfileRepository`:
    - It stores a JSON list of all profiles under `docScan.profiles`.
    - `upsert` replaces by id, evicts down to 50 by the oldest `usage.lastUsed` (never the one just upserted), and calls `bumpLastModified`.
    - `delete` removes the profile, calls `usage.forget(id)` and bumps.
    - `watch` emits the current list first, then again on each `changes` event.
  - `PrefsProfileUsageStore(SharedPreferences prefs)`, implementing `ProfileUsageStore`:
    - Key `docScan.usage.<id>`, holding `ProfileUsage` JSON.
    - `recordScan(passed: true)` increments `successCount`, resets `failStreak` and sets `lastUsed = now`.
    - `recordScan(passed: false)` increments `failStreak` and sets `lastUsed`.
    - `recordReplayMatch` increments `replayMatches`.
    - **Never** bumps `lastModified` and never touches `docScan.profiles`.
  - `KeepReceiptNotifier extends Notifier<bool>`. It watches `settingsBusProvider`, reads prefs `docScan.keepReceipt` (default `true`), and `Future<void> set(bool v)` writes prefs and calls `syncableSettingsRepositoryProvider.bumpLastModified()`. This is the `GasLogSettingsNotifier` pattern.
  - Providers:
    - `keepReceiptProvider`
    - `profileUsageStoreProvider`
    - `scanProfileRepositoryProvider`, whose `changes` is the settings bus as a stream
    - `scanProfilesProvider = StreamProvider.family<List<ScanProfile>, String>((ref, docType) => repo.watch(docType))`
    - `scanPipelineProvider`, which now passes `repo.forDocType` and `usage.all`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('SyncableSettings round-trips docScanProfiles and docScanKeepReceipt', ...);
test('repository reads/writes both keys between prefs and the bundle', ...);    // like the aiEngines round-trip test
test('a wrong-typed value in JSON is ignored, not thrown', ...);
test('upsert replaces by id and bumps lastModified once', ...);
test('cap 50: the least recently used is evicted, never the new one', ...);
test('delete forgets usage and bumps', ...);
test('recordScan never bumps lastModified nor rewrites docScan.profiles', () {
  // capture prefs 'docScan.profiles' before/after; bump counter stays 0
});
test('failStreak increments and resets on success; replay matches count', ...);
test('keepReceipt defaults true, set(false) persists and bumps', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): synced store profiles and keep-receipt setting; per-device usage counters`.

---

### Task 9: Fuel readers and the fuel receipt type

**Files:**
- Create:
  - `lib/features/doc_scan/data/fuel/general_fuel_parser_reader.dart`
  - `lib/features/doc_scan/data/fuel/profile_fuel_reader.dart`
  - `lib/features/doc_scan/data/fuel/fuel_llm_schema.dart`
  - `lib/features/doc_scan/data/fuel/llm_fuel_reader.dart`
  - `lib/features/doc_scan/domain/receipts/fuel/fuel_receipt_type.dart`
- Modify: `doc_scan_providers.dart`, to add `fuelReceiptTypeProvider` (built with `llmClientProvider`).
- Test:
  - `test/features/doc_scan/data/general_fuel_parser_reader_test.dart`
  - `test/features/doc_scan/data/profile_fuel_reader_test.dart`
  - `test/features/doc_scan/data/llm_fuel_reader_test.dart`
  - `test/features/doc_scan/domain/fuel_receipt_type_test.dart`

**Interfaces:**
- Consumes: `ReadContext` (`ocr`, `cachedOcr`, `profiles`, `usage`, `mode`), `ProfileMatcher`, `ProfileParser`, `ValueExtractors`, `fuelChecks`, `mergeFuel`, `AiProfileBlock`, `LlmClient`, `defaultReceiptCompress`.
- Produces:
  - **`ProfileFuelReader({ProfileMatcher? matcher, ProfileParser? parser})`** (`kind onDevice`). It reads `await ctx.ocr()`; null means it returns null.
    - It matches with the matcher. If the profile is a draft and `ctx.mode == provider`, it returns null (R6).
    - Otherwise it returns the parsed draft, with the unit price replaced by `fuelChecks(d).acceptedUnitPrice` when that is non-null.
  - **`GeneralFuelParserReader`** (`kind onDevice`). OCR null means null. Heuristics over `OcrText.lines`:
    - **stationName:** the first line with no digit.
    - **date:** the first line where the date extractor hits.
    - **volume:** the first line with a volume value that also contains `L`, `LITRE` or `GAL`. `GAL` sets `gallon`.
    - **unitPrice:**
      - on a line containing `@`, the unitPrice value after `@`;
      - else the first line containing `/L`, `¢` or `PRICE`.
    - **total:** money on the last line containing `TOTAL`.
    - **subtotal:** money on a line containing `FUEL` or `SUBTOTAL` before the total line.
    - **grade:** the first of `REGULAR|REG|PLUS|MID|PREMIUM|SUPREME|DIESEL` found, case-insensitively, as printed.
    - **discounts:** lines containing `DISCOUNT|SAVINGS|REWARD` with a money value, stored as `abs`.
    - **receiptNumber:** an integer on a line containing `INVOICE|RECEIPT|AUTH|TRANS`.
    - `source onDeviceParser`. Returns null when nothing is found. The cents adjustment is the same as in `ProfileFuelReader`.
  - **`LlmFuelReader(LlmClient client, {Future<Uint8List> Function(Uint8List)? compress})`** (`kind ai`):
    - It refuses a sensitive input with `LlmSensitiveRefused` before compressing, like `LlmReceiptExtractor`.
    - A PDF becomes a `DocumentPart`; an image becomes a compressed `ImagePart(..., 'image/jpeg')`.
    - `purpose: 'receipts'`, `maxTokens: 2048`.
    - `responseSchema: fuelLlmSchema`, strict-compatible like `receiptLlmSchema`: every property required and nullable, `additionalProperties: false`. It has:
      - `stationName`, `stationAddress`, `date` (ISO), `volume`, `volumeUnit` (`"L"|"gal"`), `unitPrice`, `subtotal`, `total`, `currency`, `grade`, `receiptNumber`
      - `discounts[{label, amount}]`
      - `profile{name, keywords[], labels{<one property per FuelField name>: [string]}, priceInCents, discountLabels[]}`
    - The prompt (`fuelLlmPrompt`) asks for the literal printed label text, the literal store-header keywords, and the per-unit price exactly as printed. It explicitly forbids patterns and regexes.
    - A null JSON response throws `LlmBadResponse('no json')`.
    - It maps to `FuelReceiptDraft(source: provider, ..., aiProfile: AiProfileBlock.fromJson(json['profile']))`.
  - **`FuelReceiptType(LlmClient client, {ProfileMatcher? matcher})`**, implementing `ProfiledDocumentType<FuelReceiptDraft>`:
    - `id 'fuelReceipt'`, `PagePlan(minPages: 1, maxPages: 1)`, `sensitiveImages false`, `aiPolicy allowed`.
    - `readers(ctx)` by mode (§6.3):
      - `onDevice` → `[ProfileFuelReader, GeneralFuelParserReader]`
      - `provider` → `[ProfileFuelReader, LlmFuelReader]`
      - `cloudAi` → `[ProfileFuelReader]`
    - `check(d) → fuelChecks(d).result`; `merge → mergeFuel`.
    - `matchedProfile(ctx)` matches `ctx.cachedOcr` against `ctx.profiles`, and returns null if OCR has not run.

- [ ] **Step 1: Write the failing tests.**

```dart
// general_fuel_parser_reader_test.dart
test('costcoLike: volume, price, subtotal, total, discount, grade, receipt # → passes fuelChecks', ...);
test('petroLike: ¢/L price accepted as 1.599 via the check', ...);
test('OCR null (PDF) → null', ...);                    // Review Focus 3
test('no fuel lines → null', ...);

// profile_fuel_reader_test.dart
test('trusted match parses with source profile and profileId', ...);
test('draft match in provider mode → null (AI must run)', ...);   // R6
test('draft match in onDevice mode → draft returned', ...);
test('no match → null', ...);

// llm_fuel_reader_test.dart (fake LlmClient as in llm_receipt_extractor_test.dart)
test('sends purpose receipts, fuel schema, image part', ...);
test('maps fields and the profile block', ...);
test('sensitive input refused before any request', ...);
test('null json → LlmBadResponse', ...);

// fuel_receipt_type_test.dart (DefaultScanPipeline + fake recognizer + fake LlmClient)
test('onDevice: trusted profile passes → ScanChecked via onDevice with profile; LLM never called', ...);
test('provider: no profile → LLM result ScanChecked with aiProfile set', ...);
test('cloudAi: no profile → ScanEmpty; LLM never called', ...);
test('onDevice: unreadable image → ScanEmpty', ...);   // Review Focus 3
test('provider: profile fails check, LLM passes → ScanChecked, LLM values primary', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): fuel receipt readers (profile, on-device parser, AI) and type`.

---

### Task 10: Fuel learning service

**Files:**
- Create: `lib/features/doc_scan/data/fuel_learning_service.dart`
- Modify: `doc_scan_providers.dart`, to add `fuelLearningServiceProvider`.
- Test: `test/features/doc_scan/data/fuel_learning_service_test.dart`

**Interfaces:**
- Consumes: `ScanOutcome`, `ProfileLearner`, `fuelValuesAgree`, `ProfileParser`, `ScanProfileRepository`, `ProfileUsageStore`, `FuelSavedValues`.
- Produces:
  - `FuelScanMemo { OcrText? ocr; ScanProfile? profile; FuelReceiptDraft draft; bool checked; bool aiAgreed; }`.
  - `FuelLearningService(ScanProfileRepository repo, ProfileUsageStore usage, {ProfileLearner? learner, ProfileParser? parser})` with two methods:
    - **`Future<FuelScanMemo?> afterScan(ScanOutcome<FuelReceiptDraft> o)`** returns null for `ScanEmpty`. Otherwise, with `draft` the checked draft or the best partial:
      - **The draft came from a profile** (`draft.profileId != null`): call `usage.recordScan(id, passed: o is ScanChecked)`. When not checked, call `learner.afterFailedCheck(profile, usage)`; if `definitionChanged`, call `repo.upsert`.
      - **The outcome has a draft profile and an AI draft won** (R6): replay `parser.parse(ocr, profile)` and compare it per field with the AI draft via `fuelValuesAgree`.
        - `aiAgreed` = all compared fields agree, and at least one compared.
        - Rules that disagreed are replaced from `draft.aiProfile.labels` when present; agreeing rules are kept.
        - If anything changed, call `repo.upsert`.
      - **No profile on the outcome, an AI draft with a non-empty `aiProfile`, and `ocr != null`**: `learner.fromAi(ocr, block)`, then `repo.upsert`. The memo's profile is the new one, and `aiAgreed` = the replay of the new profile against the AI draft, compared as above.
      - With `ocr == null` (a PDF), no profile is created (§6.6 step 4: images only).
    - **`Future<void> afterSave(FuelScanMemo memo, FuelSavedValues saved)`**:
      - If `memo.ocr == null`, do nothing.
      - If `memo.profile != null`, call `learner.afterSave(profile, ocr, saved, aiAgreed: memo.aiAgreed, usage: (await usage.all())[id] ?? ProfileUsage.none())`. Upsert when `definitionChanged`, and call `usage.recordReplayMatch(id)` when `replayMatched`.
      - Otherwise, call `learner.fromSave(ocr, saved)` and upsert the result when non-null.

- [ ] **Step 1: Write the failing tests** (in-memory fakes of the repository and usage store; the fake repo counts upserts).

```dart
test('ScanEmpty → null memo, no writes', ...);
test('trusted profile checked → recordScan(passed true), no upsert', ...);
test('trusted profile unchecked with failStreak 2 → demoted upsert', ...);
test('AI with no profile and OCR → draft ai profile upserted, memo.profile set', ...);
test('AI with no profile and PDF (ocr null) → nothing created', ...);   // Review Focus 3
test('provider draft profile: agreeing rules kept, others replaced from AI block', ...);
test('afterSave: replay match with aiAgreed → trusted upsert + recordReplayMatch', ...);
test('afterSave: no profile → fromSave device profile upserted', ...);
test('afterSave: ocr null → no writes', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run them to see them pass.** Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): fuel profile learning on scan and on save`.

---

### Task 11: `applyFuelDraft`

**Files:**
- Create: `lib/features/doc_scan/domain/receipts/fuel/apply_fuel_draft.dart`
- Modify: `fuel_saved_values.dart`, to add `FuelSavedValues.fromForm`.
- Test: `test/features/doc_scan/domain/apply_fuel_draft_test.dart`

**Interfaces:**
- Consumes: `FuelReceiptDraft`, `ScanProfile`, `GasStation`, `UnitConverter.convertVolume(value, fromApi, toApi)` (unit strings `'Liter'`/`'Gallon'`), and `FuelUnit`/`CurrencyCode` (R5).
- Produces:
  - `FuelFormValues` (with `copyWith`), `FuelApplyContext`, `FuelApplyResult` and `applyFuelDraft`, as in §6.10.4 with R5.
  - `factory FuelSavedValues.fromForm(FuelFormValues v, {required VolumeUnit receiptUnit, required FuelUnit formUnit})` converts the form's fuel and unit price back to receipt units. It takes `stationId` from `v.station?.id?.toString()`, `grade` from `v.grade`, and money as entered.

Rules (§6.7):
- **Empty:**
  - A field is empty when its value is null or blank.
  - On a new log (`isNew`), these also count as empty when **not** in `touched`:
    - `date`
    - `grade` when it equals `'Regular'`
    - `totalPrice`, which is auto-calculated
  - On edit, only null or blank counts.
- **Fuel:** `UnitConverter.convertVolume(volume, receiptUnitApi, ctx.fuelUnit.apiValue)`.
- **Unit price:** price per receipt unit × `UnitConverter.convertVolume(1, ctx.fuelUnit.apiValue, receiptUnitApi)`. A litre price on a gallon form is multiplied by ≈ 3.785.
- **Total:** `draft.total`, else `draft.subtotal`. When set, `totalSetManually = true`.
- **Grade:**
  - `profile.gradeMap[printed]`, case-insensitively;
  - else an exact case-insensitive match in `gradeOptions`, which returns the option's spelling;
  - else left unchanged.
- **Receipt number:** copied into `receiptNumber`.
- **Station:**
  - `profile.stationId` matched against `stations` by id;
  - else the first station whose name contains the printed name, or the reverse, case-insensitively;
  - else left null and `unmatchedStationName = draft.stationName`.
  - **Never** set a `GasStation` that is not in `stations` (Review Focus 1).
- **Discounts:**
  - When there are any, `discountLine = 'Discounts: ' + join(', ', '<label> −<amount 2dp>')`.
  - The comment becomes `discountLine` when empty, otherwise `comment + '\n' + discountLine`.
- **Currency:** `currencyMismatch = draft.currency != null && draft.currency!.toUpperCase() != ctx.currency.apiValue`.
- **Count:** `filledCount` counts each form field written: date, fuel, unitPrice, totalPrice, grade, receiptNumber, station, comment.

- [ ] **Step 1: Write the failing tests.**

```dart
test('new log: untouched defaults (today, Regular, auto total) are filled', ...);
test('new log: touched date is kept', ...);
test('edit: only blanks are filled; date/grade/total kept', ...);
test('total = amount paid and marks totalSetManually', () {
  final r = applyFuelDraft(newForm, costcoDraft /* total 70.95, subtotal 72.15 */, ctxLitre);
  expect(r.values.totalPrice, 70.95); expect(r.totalSetManually, isTrue);
});
test('litre receipt on gallon form converts volume and price the right way', () {   // Review Focus 4
  final r = applyFuelDraft(newForm, d(volume: 37.854, unit: VolumeUnit.litre, unitPrice: 1.50), ctxGallon);
  expect(r.values.fuel, closeTo(10.0, 0.001)); expect(r.values.unitPrice, closeTo(5.678, 0.001));
});
test('grade via gradeMap, then exact option, else unchanged', ...);
test('station by profile id, then name contains, else unmatchedStationName and station null', ...); // Review Focus 1
test('discount line appended to existing comment', ...);
test('currency mismatch flagged, values not converted', ...);
test('FuelSavedValues.fromForm converts back to receipt units', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run them to see them pass.** Expected: PASS.
- [ ] **Step 5: Commit** with message `feat(doc_scan): applyFuelDraft — fill-only-empty fuel form merge`.

---

### Task 12: Gas log attachments and the attachment-aware save flow

**Files:**
- Modify:
  - `lib/features/gas_log/domain/entities/gas_log.dart`: add `final NoteAttachments attachments` (default `NoteAttachments.empty`), in the constructor and `copyWith`. The class has no `==` today; add none.
  - `lib/core/data/local/local_gas_log_repository.dart`:
    - `_deserializeGasLog` sets `attachments: note.effectiveAttachments`.
    - `_createGasLogNote` passes `attachments:` (empty → `NoteAttachments.empty`), as `local_service_record_repository.dart:80` does.
    - `updateGasLog` passes `HmmNoteUpdate(content:, attachments:)`, the full set every time, as `local_service_record_repository.dart:113` does.
  - `GasLogApiRepository` and its mapper ignore attachments; they only need to compile.
- Create: `lib/features/gas_log/states/save_gas_log_state.dart`
- Test:
  - `test/core/data/local/local_gas_log_repository_attachments_test.dart`
  - `test/features/gas_log/states/save_gas_log_state_test.dart`

**Interfaces:**
- Consumes:
  - `imageAttachmentPickerProvider` (`persistToVault`, `persistFileToVault`)
  - `vaultStoreProvider`, `dataModeProvider`
  - the gas log repository provider that `create_gas_log_usecase.dart` reads
  - `gasStationsStateProvider.notifier.getOrCreateStation`
  - `PickedImageBytes`, `PickedFileBytes`, `VaultRef`
- Produces: `SaveGasLogState extends AsyncNotifier<GasLog?>` with `saveGasLogStateProvider`, and this method:

```dart
Future<void> save({
  required int autoId,
  required GasLog gasLog,
  required int? editingId,            // null = create
  required bool isHistorical,
  List<PickedImageBytes> pendingImages = const [],
  List<PickedFileBytes> pendingFiles = const [],
  List<VaultRef> retained = const [],
  List<VaultRef> removed = const [],
});
```

The save follows `MutateServiceRecordState.save` (`lib/features/automobile_records/states/mutate_service_record_state.dart:45-133`) steps 1–5:
1. Create (historical or live use case) or update the log.
2. Persist the picks only when `!cloudApi && hasPicks`.
3. Merge, rebuilding from the stored attachments on edit via `copyWith`.
4. Update the log with the attachments when `isEdit || attachments.isNotEmpty || removed.isNotEmpty`.
5. Delete the removed bytes after the write.

It keeps today's create/update behaviour:
- Station resolution when `stationName` is set without `stationId`.
- The live path refreshes `automobilesStateProvider`.
- Both paths refresh `gasLogsStateProvider`.
- `state` ends as `AsyncData(savedLog)`.

`CreateGasLogState` and `UpdateGasLogState` stay for any other callers.

- [ ] **Step 1: Write the failing tests.**

```dart
// repository (in-memory Drift, as the other local repository tests do)
test('create with attachments → read back projects them', ...);
test('update keeps receiptNumber and the attachments the caller round-trips', ...);   // Review Focus 2
test('unknown attachment entries survive an edit (copyWith base)', ...);              // Review Focus 2

// save_gas_log_state_test.dart (ProviderContainer, fake picker + vault store)
test('new log with a pending image persists under the new note id and writes attachments', ...);
test('new log without picks never touches the vault', ...);
test('edit with a removed ref deletes bytes only after the write', ...);
test('cloudApi skips vault work entirely', ...);
test('station name without id is resolved like today', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS, with existing gas log tests unchanged.
- [ ] **Step 5: Commit** with message `feat(gas_log): receipt attachments projection and attachment-aware save flow`.

---

### Task 13: Gas log form — scan card, Receipt #, Keep receipt, learning on save

**Files:**
- Modify: `lib/features/gas_log/presentation/screens/gas_log_form_screen.dart`
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`, then run `flutter gen-l10n`.
- Test: `test/features/gas_log/gas_log_form_scan_test.dart`

**Interfaces:**
- Consumes:
  - `showScanSourceSheet`, `ScanSource`, `runScanWithConsent`, `ScanAttempt` (Task 4)
  - `scanPipelineProvider`, `fuelReceiptTypeProvider` (Task 9)
  - `fuelLearningServiceProvider`, `FuelScanMemo` (Task 10)
  - `applyFuelDraft`, `FuelFormValues`, `FuelApplyContext`, `FuelSavedValues.fromForm` (Task 11)
  - `saveGasLogStateProvider` (Task 12)
  - `keepReceiptProvider` (Task 8)
  - `receiptPdfSupported`, `receiptExtractorModeProvider`, `llmEngineSettingsProvider`
  - `AttachmentsSection`, `gasStationsStateProvider`, `gasLogSettingsProvider`, `dataModeProvider`

Form behaviour:
- **State:**
  - `Set<FuelField> _touched`. User edits of date, grade, total, fuel, unit price, station and receipt number add to it. The programmatic setters do not.
  - `_receiptNumberCtrl`: a new optional field labelled `l.gasLogReceiptNumber` "Receipt #", placed after the station field.
    - It is populated from `gasLog.receiptNumber` in `_populateForm` and sent on save. This fixes the dropped value on edit.
  - `_retained` (the loaded log's attachment refs), `_removed`, `_pendingReceipt` (one `PickedImageBytes` or `PickedFileBytes`), and `FuelScanMemo? _memo`.
- **Scan card:**
  - It appears at the top of the form. Its title is `l.recordsScanReceipt`, and its subtitle is the mode label as in the service form's `_ScanReceiptCard`. A progress indicator shows while scanning.
  - Its tap runs, in order:
    1. `await ref.read(llmEngineSettingsProvider.notifier).ready`.
    2. `showScanSourceSheet(pdfEnabled: receiptPdfSupported(mode, engines))`.
    3. Pick. A cancel returns.
    4. Set `_pendingReceipt`, replacing any earlier one (Review Focus 5).
    5. `runScanWithConsent(context, ref, () => pipeline.run(fuelType, ScanInput(bytes, contentType)))`.
    6. On an outcome, `_memo = await learning.afterScan(outcome)`.
    7. Then `applyFuelDraft`.
  - No `ensureHmmSignedIn` is needed: fuel never calls the Hmm API.
- **Applying:**
  - Write controllers through the existing `*WithoutNotify` setters. When `totalSetManually`, set `_totalPriceManuallyEdited = true`.
  - Never set `_selectedStation` to a station outside `gasStationsStateProvider`.
  - Snackbar copy (new ARB keys):
    - `docScanFilledFields(n)`: "Filled {n} fields — review before saving"
    - plus `docScanUnchecked` "Values didn't add up — check them" for `ScanUnchecked`
    - plus `docScanNewProfile` "From a new store profile — check" when the outcome's profile is a draft and the draft came from it
    - plus `docScanStationUnmatched(name)` "Station not found: {name}"
    - plus `docScanCurrencyMismatch(code)` "Receipt is in {code}; amounts not converted"
  - `ScanEmpty` → `docScanNothingFound` "Couldn't read this receipt."
  - `ScanAttemptMessage` → its text.
  - Null (consent declined) → nothing.
- **Keep receipt switch:**
  - It is shown when `_pendingReceipt != null` and `dataMode != cloudApi`.
  - It is a `SwitchListTile.adaptive`, labelled `l.docScanKeepReceipt` "Keep receipt".
  - Its initial value is `ref.read(keepReceiptProvider)`; a change calls `ref.read(keepReceiptProvider.notifier).set(v)`.
- **AttachmentsSection:** it shows `_retained` + `_pendingReceipt`, with `editable: true`. Remove moves a retained ref to `_removed` or clears the pending pick. It is hidden in cloudApi.
- **Save:**
  - Build the `GasLog` as today, plus `receiptNumber` and `attachments`. When no station is selected, both `stationId` and `stationName` are null (Review Focus 1).
  - Call `saveGasLogStateProvider.notifier.save(...)`. Include the pending receipt only when keep is on.
  - One `ref.listen` on `saveGasLogStateProvider` replaces the two existing listeners. It keeps the existing success copy (`l.gasLogCreated` / the edit copy) and error snackbar, then pops.
  - After a successful save, when `_memo != null`, call `learning.afterSave(_memo!, FuelSavedValues.fromForm(...))`. Learning errors are caught and logged with `debugPrint`; the save is never reported as failed.

- [ ] **Step 1: Write the failing widget tests.** Override these providers:
  - `scanPipelineProvider`: a fake returning scripted outcomes
  - `imageByteSourceProvider`
  - `fuelLearningServiceProvider`: a recording fake
  - `saveGasLogStateProvider`: a recording notifier
  - `dataModeProvider`, `keepReceiptProvider`, `gasStationsStateProvider`, `gasLogSettingsProvider`

```dart
testWidgets('scan card opens the sheet; PDF disabled in onDevice mode', ...);
testWidgets('checked scan fills fuel, price, total (amount paid), receipt # and shows Filled N', ...);
testWidgets('unchecked scan adds the "didn\'t add up" line', ...);
testWidgets('unmatched station: snackbar names it; save sends no stationName', ...);   // Review Focus 1
testWidgets('Keep receipt on → save receives the pending image', ...);
testWidgets('Keep receipt off → save receives no pending image; setting persisted', ...);
testWidgets('second scan replaces the first pending receipt', ...);                    // Review Focus 5
testWidgets('Keep receipt hidden in cloudApi', ...);
testWidgets('consent decline leaves the form untouched', ...);
testWidgets('edit: receipt # loaded and saved back unchanged', ...);                   // Review Focus 2
testWidgets('after save, learning afterSave is called with the memo', ...);
```

- [ ] **Step 2: Run them to see them fail.**
  Run: `flutter test test/features/gas_log/gas_log_form_scan_test.dart`
  Expected: FAIL.
- [ ] **Step 3: Implement the form changes and the ARB keys (en + zh), then run `flutter gen-l10n`.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS, including `icon_button_guard_test`.
- [ ] **Step 5: Commit** with message `feat(gas_log): scan a fuel receipt to fill the form; Receipt # field; keep-receipt switch`.

---

### Task 14: Settings → Scan profiles screen

**Files:**
- Create: `lib/features/doc_scan/presentation/scan_profiles_screen.dart`
- Modify:
  - `lib/core/navigation/router_config.dart`: a child of `/settings` beside `videos`, with `path: 'scan-profiles'`, `name: RouterNames.scanProfiles.name`.
  - The `RouterNames` enum.
  - `lib/core/help/help_registry.dart`: `HelpId.scanProfiles` and its case.
  - `lib/features/doc_scan/presentation/receipt_extraction_settings_section.dart`: add a "Scan profiles" row (`l.docScanProfilesTitle`) that pushes the route.
  - The ARB files (en + zh).
- Test: `test/features/doc_scan/presentation/scan_profiles_screen_test.dart`

**Interfaces:**
- Consumes: `scanProfilesProvider('fuelReceipt')`, `profileUsageStoreProvider`, `scanProfileRepositoryProvider`, `showUndoableAction`, `HelpButton`, `HmmIconButton`.
- Produces: `ScanProfilesScreen`.
  - Each row shows the name, a status label (`docScanProfileTrusted` "Trusted" / `docScanProfileDraft` "Learning"), `docScanProfileScans(n)` "{n} scans" from `successCount`, and the last used date (or `docScanProfileNeverUsed` "Never used").
  - Delete: swipe (Dismissible) on Android; on iOS, a long-press `CupertinoContextMenu` or action sheet with Delete.
  - Delete runs `showUndoableAction`. It commits `repo.delete(id)` right away, and undo calls `repo.upsert(captured)`. No `ref`/`context` is used after an await.
  - The empty state reads `docScanProfilesEmpty` "No store profiles yet. Scan a fuel receipt to start one."
  - Help: `helpScanProfilesTitle`, `helpScanProfilesSummary`, `helpScanProfilesDeleteTitle`/`Body`. The entry's icon is `Icons.delete_outline`.

- [ ] **Step 1: Write the failing widget tests.**

```dart
testWidgets('lists profiles with status, scan count, last used', ...);
testWidgets('empty state', ...);
testWidgets('delete removes, undo restores the same profile', ...);
testWidgets('has a HelpButton and the help entry resolves', ...);
testWidgets('settings section row navigates to /settings/scan-profiles', ...);
```

- [ ] **Step 2: Run them to see them fail.** Expected: FAIL.
- [ ] **Step 3: Implement, add the ARB keys, then run `flutter gen-l10n`.**
- [ ] **Step 4: Run the suite.**
  Run: `flutter test && flutter analyze`
  Expected: PASS, including the help-registry tests and `icon_button_guard_test`.
- [ ] **Step 5: Commit** with message `feat(doc_scan): Settings → Scan profiles screen`.

---

## Spec coverage map

| Spec | Task |
|---|---|
| G1 / §6.1 module shape | 1, 2 |
| G3 / §6.8 service receipt unchanged | 1, 4 |
| G4 / §6.9 licence via PagePlan | 2 |
| G5 / §6.4 IDs never to AI (two guards + pin test) | 2, 3 |
| §6.3 pipeline + mode table | 3, 9 |
| §6.5 fuel draft, checks, ¢/L | 5 |
| §6.6 profiles: model, matching, parsing | 6 |
| §6.6 learning steps 1–6 | 7, 10 |
| §6.6 storage / sync / cap / counters | 8 |
| G6 / §6.7 Keep receipt | 8, 13 |
| §6.7 form apply rules | 11, 13 |
| §6.7 attachments + save flow, Receipt # bug | 12, 13 |
| §6.7 consent helper, one LLM purpose | 4, 9 |
| G7 / §6.6 Scan profiles screen | 14 |
| §8 testing list | each task's Step 1 |

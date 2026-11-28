import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/picker/file_byte_source.dart';
import 'package:hmm_console/core/data/attachments/picker/image_attachment_picker.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/core/data/attachments/resolver/attachment_resolver.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/engines/engine_presets.dart';
import 'package:hmm_console/core/llm/engines/llm_engine.dart';
import 'package:hmm_console/core/llm/engines/llm_engine_registry.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:hmm_console/core/llm/adapters/llm_adapter.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/core/llm/llm_key_store.dart';
import 'package:hmm_console/features/doc_scan/data/fuel_learning_service.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile_repository.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_type.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/features/doc_scan/providers/keep_receipt_provider.dart';
import 'package:hmm_console/features/doc_scan/providers/receipt_extractor_providers.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_log.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_station.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/gas_log_form_screen.dart';
import 'package:hmm_console/features/gas_log/providers/location_provider.dart';
import 'package:hmm_console/features/gas_log/providers/selected_automobile_provider.dart';
import 'package:hmm_console/features/gas_log/states/automobiles_state.dart';
import 'package:hmm_console/features/gas_log/states/gas_logs_state.dart';
import 'package:hmm_console/features/gas_log/states/gas_stations_state.dart';
import 'package:hmm_console/features/gas_log/states/save_gas_log_state.dart';
import 'package:hmm_console/features/settings/domain/gas_log_settings.dart';
import 'package:hmm_console/features/settings/domain/gas_log_units.dart';
import 'package:hmm_console/features/settings/providers/gas_log_settings_provider.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

// ---------------------------------------------------------------- fakes ---

class _Pipeline implements ScanPipeline {
  _Pipeline(this.queue);

  /// Each entry is a fuel `ScanOutcome` or an exception to throw.
  final List<Object> queue;
  final inputs = <ScanInput>[];

  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async {
    inputs.add(input);
    final next = queue.removeAt(0);
    if (next is Exception) throw next;
    return next as ScanOutcome<D>;
  }
}

class _ImageSource implements ImageByteSource {
  _ImageSource(this.picks);
  final List<PickedImageBytes> picks;
  @override
  Future<PickedImageBytes?> pick(AttachmentPickSource source) async =>
      picks.isEmpty ? null : picks.removeAt(0);
}

class _Repo implements ScanProfileRepository {
  _Repo({this.throwOnUpsert = false});
  final bool throwOnUpsert;
  final upserts = <ScanProfile>[];
  @override
  Future<List<ScanProfile>> forDocType(String docType) async => const [];
  @override
  Stream<List<ScanProfile>> watch(String docType) => const Stream.empty();
  @override
  Future<void> upsert(ScanProfile profile) async {
    if (throwOnUpsert) throw StateError('disk full');
    upserts.add(profile);
  }

  @override
  Future<void> delete(String id) async {}
}

class _Usage implements ProfileUsageStore {
  @override
  Future<Map<String, ProfileUsage>> all() async => const {};
  @override
  Future<void> recordScan(String id, {required bool passed}) async {}
  @override
  Future<void> recordReplayMatch(String id) async {}
  @override
  Future<void> forget(String id) async {}
}

class _SaveCall {
  _SaveCall({
    required this.autoId,
    required this.gasLog,
    required this.editingId,
    required this.pendingImages,
    required this.pendingFiles,
    required this.retained,
    required this.removed,
  });
  final int autoId;
  final GasLog gasLog;
  final int? editingId;
  final List<PickedImageBytes> pendingImages;
  final List<PickedFileBytes> pendingFiles;
  final List<VaultRef> retained;
  final List<VaultRef> removed;
}

class _RecordingSave extends SaveGasLogState {
  _RecordingSave(this.calls);
  final List<_SaveCall> calls;

  @override
  Future<void> save({
    required int autoId,
    required GasLog gasLog,
    required int? editingId,
    required bool isHistorical,
    List<PickedImageBytes> pendingImages = const [],
    List<PickedFileBytes> pendingFiles = const [],
    List<VaultRef> retained = const [],
    List<VaultRef> removed = const [],
  }) async {
    calls.add(
      _SaveCall(
        autoId: autoId,
        gasLog: gasLog,
        editingId: editingId,
        pendingImages: [...pendingImages],
        pendingFiles: [...pendingFiles],
        retained: [...retained],
        removed: [...removed],
      ),
    );
    state = AsyncData(gasLog.copyWith(id: editingId ?? 99));
  }
}

class _Keep extends KeepReceiptNotifier {
  _Keep(this.initial, this.sets);
  final bool initial;
  final List<bool> sets;
  @override
  bool build() => initial;
  @override
  Future<void> set(bool v) async {
    sets.add(v);
    state = v;
  }
}

class _Mode extends DataModeNotifier {
  _Mode(this.m);
  final DataMode m;
  @override
  DataMode build() => m;
}

class _ExtractorMode extends ReceiptExtractorModeNotifier {
  _ExtractorMode(this.m);
  final ReceiptExtractorMode m;
  @override
  ReceiptExtractorMode build() => m;
}

class _Engines extends LlmEngineSettingsNotifier {
  _Engines(this.s);
  final LlmEngineSettings s;
  @override
  Future<void> get ready => Future.value();
  @override
  LlmEngineSettings build() => s;
}

class _Keys extends LlmKeyStore {
  @override
  Future<void> setConsent(String id, String host) async {}
  @override
  Future<bool> hasConsent(String id, String host) async => false;
}

class _Settings extends GasLogSettingsNotifier {
  @override
  GasLogSettings build() => const GasLogSettings(
    distanceUnit: DistanceUnit.kilometer,
    fuelUnit: FuelUnit.liter,
    currency: CurrencyCode.cad,
  );
}

class _SelectedAuto extends SelectedAutomobileNotifier {
  @override
  int? build() => 7;
}

class _Autos extends AutomobilesState {
  @override
  Future<List<Automobile>> build() async => const [];
}

class _Logs extends GasLogsState {
  _Logs(this.logs);
  final List<GasLog> logs;
  @override
  Future<GasLogsData> build() async => GasLogsData(items: logs);
}

class _Stations extends GasStationsState {
  _Stations(this.stations);
  final List<GasStation> stations;
  @override
  Future<List<GasStation>> build() async => stations;
}

class _NullResolver implements IAttachmentResolver {
  const _NullResolver();
  @override
  Future<Uint8List?> resolve(AttachmentRef ref) async => null;
}

// -------------------------------------------------------------- fixtures --

const _esso = GasStation(id: 1, name: 'Esso Main St');
const _shell = GasStation(id: 2, name: 'Shell Downtown');

// A valid 1x1 PNG (the attachments section decodes pending images).
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

PickedImageBytes _pick(int b) => PickedImageBytes(
  bytes: _png,
  originalName: 'r$b.png',
  contentType: 'image/png',
);

FuelReceiptDraft _draft({String? station = 'Shell'}) => FuelReceiptDraft(
  source: DraftSource.onDeviceParser,
  stationName: station,
  date: DateTime(2026, 11, 20),
  volume: 40,
  volumeUnit: VolumeUnit.litre,
  unitPrice: 1.459,
  subtotal: 58.36,
  // Amount paid differs from volume x price (58.36): the form must keep it.
  total: 56.36,
  receiptNumber: 'R-123',
  currency: 'CAD',
);

const _ocr = OcrText(['SHELL CANADA', 'TOTAL 56.36']);

ScanOutcome<FuelReceiptDraft> _checked({String? station = 'Shell'}) =>
    ScanChecked<FuelReceiptDraft>(
      draft: _draft(station: station),
      via: ReaderKind.onDevice,
      ocr: _ocr,
    );

LlmEngineSettings _oneEngine({bool pdf = false}) => LlmEngineSettings(
  engines: [
    presetEngine(
      LlmEngineKind.openai,
      id: 'a',
      label: 'MyAI',
      model: 'm',
    ).copyWith(
      capabilities: LlmCapabilities(
        vision: true,
        pdf: pdf,
        streaming: true,
        structuredOutput: StructuredOutput.native,
      ),
    ),
  ],
  defaultId: 'a',
  routes: const {},
);

class _H {
  _H(this.container, this.pipeline, this.repo);
  final ProviderContainer container;
  final _Pipeline pipeline;
  final _Repo repo;
  final saves = <_SaveCall>[];
  final keepSets = <bool>[];
}

Future<_H> _pump(
  WidgetTester t, {
  List<Object> outcomes = const [],
  List<PickedImageBytes>? picks,
  ReceiptExtractorMode mode = ReceiptExtractorMode.onDevice,
  LlmEngineSettings? engines,
  DataMode dataMode = DataMode.local,
  bool keep = true,
  List<GasStation> stations = const [_esso, _shell],
  List<GasLog> logs = const [],
  int? editId,
  bool learningThrows = false,
  // Real pipeline: the app's own scan pipeline, fuel type and learning
  // service, with only the text reader and the AI client faked.
  TextRecognizer? recognizer,
  LlmClient? llmClient,
}) async {
  SharedPreferences.setMockInitialValues({});
  final real = recognizer != null;
  t.view.physicalSize = const Size(1200, 3200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  final pipeline = _Pipeline([...outcomes]);
  final repo = _Repo(throwOnUpsert: learningThrows);
  late final _H h;
  final c = ProviderContainer(
    overrides: [
      if (real) ...[
        textRecognizerProvider.overrideWithValue(recognizer),
        if (llmClient != null) ...[
          llmClientProvider.overrideWithValue(llmClient),
          // The image compressor is a platform plugin.
          fuelReceiptTypeProvider.overrideWith(
            (ref) => FuelReceiptType(llmClient, compress: (b) async => b),
          ),
        ],
      ] else
        scanPipelineProvider.overrideWithValue(pipeline),
      imageByteSourceProvider.overrideWithValue(
        _ImageSource(picks ?? [_pick(1), _pick(2), _pick(3)]),
      ),
      if (!real)
        fuelLearningServiceProvider.overrideWith(
          (ref) async => FuelLearningService(repo, _Usage()),
        ),
      saveGasLogStateProvider.overrideWith(() => _RecordingSave(h.saves)),
      dataModeProvider.overrideWith(() => _Mode(dataMode)),
      keepReceiptProvider.overrideWith(() => _Keep(keep, h.keepSets)),
      gasStationsStateProvider.overrideWith(() => _Stations(stations)),
      gasLogSettingsProvider.overrideWith(_Settings.new),
      receiptExtractorModeProvider.overrideWith(() => _ExtractorMode(mode)),
      llmEngineSettingsProvider.overrideWith(
        () => _Engines(engines ?? LlmEngineSettings.empty),
      ),
      llmKeyStoreProvider.overrideWithValue(_Keys()),
      selectedAutomobileIdProvider.overrideWith(_SelectedAuto.new),
      automobilesStateProvider.overrideWith(_Autos.new),
      gasLogsStateProvider.overrideWith(() => _Logs(logs)),
      currentPositionProvider.overrideWith((ref) async => null),
      attachmentResolverProvider.overrideWith(
        (ref) async => const _NullResolver(),
      ),
    ],
  );
  h = _H(c, pipeline, repo);
  addTearDown(c.dispose);
  await c.read(gasLogsStateProvider.future);
  await c.read(gasStationsStateProvider.future);

  final router = GoRouter(
    initialLocation: '/form',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
        routes: [
          GoRoute(
            path: 'form',
            builder: (_, _) => GasLogFormScreen(gasLogId: editId),
          ),
        ],
      ),
    ],
  );
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return h;
}

Future<void> _scan(WidgetTester t) async {
  await t.tap(find.text('Scan a receipt'));
  await t.pumpAndSettle();
  await t.tap(find.text('Choose a photo'));
  await t.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

String _text(WidgetTester t, String label) =>
    t.widget<TextField>(_field(label)).controller!.text;

/// Drops the scan snackbar so the next one shows at once.
Future<void> _clearSnack(WidgetTester t) async {
  t
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .removeCurrentSnackBar();
  await t.pumpAndSettle();
}

Future<void> _submit(WidgetTester t, {String button = 'Create'}) async {
  if (_text(t, 'Odometer (km)').isEmpty) {
    await t.enterText(_field('Odometer (km)'), '12345');
  }
  await t.tap(find.text(button));
  await t.pumpAndSettle();
}

GasLog _stored() => GasLog(
  id: 5,
  date: DateTime(2026, 10, 1),
  automobileId: 7,
  odometer: 10000,
  odometerUnit: 'Kilometer',
  distance: 400,
  distanceUnit: 'Kilometer',
  fuel: 35,
  fuelUnit: 'Liter',
  fuelGrade: 'Regular',
  totalPrice: 50,
  unitPrice: 1.43,
  stationId: 1,
  stationName: 'Esso Main St',
  receiptNumber: 'R-777',
  attachments: NoteAttachments(
    files: const [
      VaultRef(
        path: 'notes/5/receipt.pdf',
        originalName: 'receipt.pdf',
        contentType: 'application/pdf',
        byteSize: 10,
      ),
    ],
  ),
);


// ------------------------------------------------ real-pipeline fakes ---

class _Recognizer implements TextRecognizer {
  _Recognizer(this.text);
  final OcrText? text;
  @override
  Future<OcrText?> recognize(ScanInput input) async => text;
}

class _ConsentedKeys extends LlmKeyStore {
  @override
  Future<bool> hasConsent(String id, String host) async => true;
  @override
  Future<String?> readKey(String id) async => 'sk-test';
}

class _FakeAdapter implements LlmAdapter {
  _FakeAdapter(this.reply);
  final String reply;
  int calls = 0;
  @override
  WireFormat get format => WireFormat.openAiCompatible;
  @override
  Future<LlmResponse> complete(
    LlmEngine engine,
    String? key,
    LlmRequest request, {
    required String model,
    CancelToken? cancel,
  }) async {
    calls++;
    return LlmResponse(text: reply, stopReason: LlmStopReason.end);
  }

  @override
  Stream<LlmEvent> stream(
    LlmEngine engine,
    String? key,
    LlmRequest request, {
    required String model,
    CancelToken? cancel,
  }) => const Stream.empty();
}

const _petroLines = OcrText([
  'PETRO-CANADA',
  '123 MAIN ST',
  '2026-11-20 14:02',
  'PUMP 4 REGULAR',
  'VOLUME 40.000 L',
  'PRICE/L \$1.459',
  'FUEL SALE \$58.36',
  'TOTAL \$58.36',
]);

const _aiReply = '{"stationName":"Petro-Canada","stationAddress":null,'
    '"date":"2026-11-20","volume":40,"volumeUnit":"L","unitPrice":1.459,'
    '"subtotal":null,"total":58.36,"currency":"CAD","grade":"Regular",'
    '"receiptNumber":null,"discounts":[],"profile":{"name":"Petro-Canada",'
    '"keywords":["PETRO-CANADA"],"labels":{'
    '"date":[],"volume":[],"unitPrice":[],"subtotal":[],"total":[],'
    '"grade":[],"receiptNumber":[],"stationName":[],"stationAddress":[]},'
    '"priceInCents":false,"discountLabels":[]}}';

// ----------------------------------------------------------------- tests --

void main() {
  testWidgets('scan card opens the sheet; PDF disabled in onDevice mode', (
    t,
  ) async {
    await _pump(t);
    expect(find.text('Scan a receipt'), findsOneWidget);
    await t.tap(find.text('Scan a receipt'));
    await t.pumpAndSettle();
    expect(find.text('Choose a photo'), findsOneWidget);
    final pdf = t.widget<ListTile>(
      find.widgetWithText(ListTile, 'Choose a PDF'),
    );
    expect(pdf.enabled, isFalse);
  });

  testWidgets('PDF disabled in cloudAi; card does not offer PDF', (t) async {
    await _pump(t, mode: ReceiptExtractorMode.cloudAi);
    expect(find.textContaining('or PDF'), findsNothing);
    await t.tap(find.text('Scan a receipt'));
    await t.pumpAndSettle();
    final pdf = t.widget<ListTile>(
      find.widgetWithText(ListTile, 'Choose a PDF'),
    );
    expect(pdf.enabled, isFalse);
  });

  testWidgets('PDF enabled for a provider engine that reads PDFs', (t) async {
    await _pump(
      t,
      mode: ReceiptExtractorMode.provider,
      engines: _oneEngine(pdf: true),
    );
    expect(find.textContaining('or PDF'), findsOneWidget);
    await t.tap(find.text('Scan a receipt'));
    await t.pumpAndSettle();
    final pdf = t.widget<ListTile>(
      find.widgetWithText(ListTile, 'Choose a PDF'),
    );
    expect(pdf.enabled, isTrue);
  });

  testWidgets(
    'checked scan fills fuel, price, total (amount paid), receipt # and shows Filled N',
    (t) async {
      final h = await _pump(t, outcomes: [_checked()]);
      await _scan(t);
      expect(h.pipeline.inputs.single.contentType, 'image/png');
      expect(_text(t, 'Fuel (L)'), '40');
      expect(_text(t, r'Unit Price ($/L)'), '1.459');
      expect(_text(t, r'Total Price ($)'), '56.36');
      expect(_text(t, 'Receipt #'), 'R-123');
      expect(find.text('Shell Downtown'), findsOneWidget);
      // date, fuel, unit price, total, receipt #, station
      expect(
        find.textContaining('Filled 6 fields — review before saving'),
        findsOneWidget,
      );

      // Auto-calc never overwrites the scanned amount paid.
      await t.enterText(_field('Fuel (L)'), '41');
      await t.pump();
      expect(_text(t, r'Total Price ($)'), '56.36');
    },
  );

  testWidgets('unchecked scan adds the "didn\'t add up" line', (t) async {
    await _pump(
      t,
      outcomes: [
        ScanUnchecked<FuelReceiptDraft>(
          bestPartial: _draft(),
          problems: const ['volume x price'],
          ocr: _ocr,
        ),
      ],
    );
    await _scan(t);
    expect(find.textContaining('Filled 6 fields'), findsOneWidget);
    expect(
      find.textContaining("Values didn't add up — check them"),
      findsOneWidget,
    );
  });

  testWidgets(
    'unmatched station: snackbar names it; save sends no stationName',
    (t) async {
      final h = await _pump(
        t,
        outcomes: [_checked(station: 'Petro Northside')],
      );
      await _scan(t);
      expect(
        find.textContaining('Station not found: Petro Northside'),
        findsOneWidget,
      );
      // The station stays empty: saving is blocked, nothing is auto-created.
      await _clearSnack(t);
      await _submit(t);
      expect(h.saves, isEmpty);
      expect(find.text('Please select or enter a gas station'), findsOneWidget);

      // Picking a real station saves that one, never the scanned name.
      await t.enterText(
        find.widgetWithText(TextFormField, 'Station Name'),
        'Esso Main St',
      );
      await t.pump();
      await _submit(t);
      expect(h.saves, hasLength(1));
      expect(h.saves.single.gasLog.stationId, 1);
      expect(h.saves.single.gasLog.stationName, 'Esso Main St');
    },
  );

  testWidgets('Keep receipt on → save receives the pending image', (t) async {
    final h = await _pump(t, outcomes: [_checked()]);
    await _scan(t);
    expect(find.text('Keep receipt'), findsOneWidget);
    await _submit(t);
    final call = h.saves.single;
    expect(call.pendingImages, hasLength(1));
    expect(call.pendingImages.single.originalName, 'r1.png');
    expect(call.pendingFiles, isEmpty);
    expect(call.gasLog.receiptNumber, 'R-123');
    expect(call.gasLog.stationId, 2);
    expect(call.gasLog.totalPrice, 56.36);
  });

  testWidgets(
    'Keep receipt off → save receives no pending image; setting persisted',
    (t) async {
      final h = await _pump(t, outcomes: [_checked()]);
      await _scan(t);
      await t.tap(find.text('Keep receipt'));
      await t.pumpAndSettle();
      expect(h.keepSets, [false]);
      await _submit(t);
      expect(h.saves.single.pendingImages, isEmpty);
      expect(h.saves.single.pendingFiles, isEmpty);
    },
  );

  testWidgets('second scan replaces the first pending receipt', (t) async {
    final h = await _pump(t, outcomes: [_checked(), _checked()]);
    await _scan(t);
    await _scan(t);
    expect(h.pipeline.inputs, hasLength(2));
    expect(find.byKey(const Key('att-0')), findsOneWidget);
    expect(find.byKey(const Key('att-1')), findsNothing);
    await _submit(t);
    expect(h.saves.single.pendingImages, hasLength(1));
    expect(h.saves.single.pendingImages.single.originalName, 'r2.png');
  });

  testWidgets('attachments section: no add actions, kept receipt removable', (
    t,
  ) async {
    await _pump(t, outcomes: [_checked()]);
    expect(find.text('Attachments'), findsOneWidget);
    expect(find.byKey(const Key('att-add-image')), findsNothing);
    expect(find.byKey(const Key('att-add-pdf')), findsNothing);
    await _scan(t);
    expect(find.byKey(const Key('att-0')), findsOneWidget);
    await t.tap(find.byKey(const Key('att-remove-0')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('att-0')), findsNothing);
  });

  ScanOutcome<FuelReceiptDraft> receiptA() => ScanChecked<FuelReceiptDraft>(
    draft: _draft().copyWith(
      grade: 'Premium',
      discounts: const [FuelDiscount('Member', 1.20)],
    ),
    via: ReaderKind.onDevice,
    ocr: _ocr,
  );

  ScanOutcome<FuelReceiptDraft> receiptB() => ScanChecked<FuelReceiptDraft>(
    draft: FuelReceiptDraft(
      source: DraftSource.onDeviceParser,
      stationName: 'Esso',
      date: DateTime(2026, 11, 22),
      volume: 30,
      volumeUnit: VolumeUnit.litre,
      unitPrice: 1.5,
      total: 45,
      receiptNumber: 'R-456',
      currency: 'CAD',
      discounts: const [FuelDiscount('Promo', 0.50)],
    ),
    via: ReaderKind.onDevice,
    ocr: const OcrText(['ESSO', 'TOTAL 45.00']),
  );

  testWidgets('re-scan without edits: every scan-filled field is B\'s', (
    t,
  ) async {
    final h = await _pump(t, outcomes: [receiptA(), receiptB()]);
    await _scan(t);
    expect(_text(t, 'Receipt #'), 'R-123');
    await _clearSnack(t);
    await _scan(t);
    expect(_text(t, 'Fuel (L)'), '30');
    expect(_text(t, r'Unit Price ($/L)'), '1.5');
    expect(_text(t, r'Total Price ($)'), '45');
    expect(_text(t, 'Receipt #'), 'R-456');
    expect(_text(t, 'Comment (optional)'), 'Discounts: Promo −0.50');
    expect(find.text('Esso Main St'), findsOneWidget);
    expect(find.text('Shell Downtown'), findsNothing);
    await _clearSnack(t);
    await _submit(t);
    final log = h.saves.single.gasLog;
    expect(log.date, DateTime(2026, 11, 22));
    expect(log.fuelGrade, 'Regular');
    expect(log.stationId, 1);
    expect(log.fuel, 30);
    expect(log.unitPrice, 1.5);
    expect(log.totalPrice, 45);
    expect(log.receiptNumber, 'R-456');
    expect(log.comment, 'Discounts: Promo −0.50');
  });

  testWidgets('re-scan keeps the user\'s edit; the rest comes from B', (
    t,
  ) async {
    final h = await _pump(t, outcomes: [receiptA(), receiptB()]);
    await t.enterText(_field('Comment (optional)'), 'Road trip');
    await _scan(t);
    expect(
      _text(t, 'Comment (optional)'),
      'Road trip\nDiscounts: Member −1.20',
    );
    await _clearSnack(t);
    await t.enterText(_field('Fuel (L)'), '41');
    await t.pump();
    await _scan(t);
    expect(_text(t, 'Fuel (L)'), '41');
    expect(_text(t, r'Unit Price ($/L)'), '1.5');
    expect(_text(t, r'Total Price ($)'), '45');
    expect(_text(t, 'Receipt #'), 'R-456');
    expect(_text(t, 'Comment (optional)'), 'Road trip\nDiscounts: Promo −0.50');
    await _clearSnack(t);
    await _submit(t);
    expect(h.saves.single.gasLog.date, DateTime(2026, 11, 22));
    expect(h.saves.single.gasLog.fuel, 41);
  });

  testWidgets('Keep receipt hidden in cloudApi', (t) async {
    final h = await _pump(
      t,
      outcomes: [_checked()],
      dataMode: DataMode.cloudApi,
    );
    await _scan(t);
    expect(_text(t, 'Fuel (L)'), '40');
    expect(find.text('Keep receipt'), findsNothing);
    expect(find.text('Attachments'), findsNothing);
    await _submit(t);
    expect(h.saves.single.pendingImages, isEmpty);
  });

  testWidgets('consent decline leaves the form untouched', (t) async {
    final h = await _pump(
      t,
      outcomes: [const LlmConsentRequired()],
      mode: ReceiptExtractorMode.provider,
      engines: _oneEngine(),
    );
    await t.tap(find.text('Scan a receipt'));
    await t.pumpAndSettle();
    await t.tap(find.text('Choose a photo'));
    // The scan spinner animates while the consent sheet is up.
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(h.pipeline.inputs, hasLength(1));
    expect(_text(t, 'Fuel (L)'), isEmpty);
    expect(_text(t, 'Receipt #'), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('edit: receipt # loaded and saved back unchanged', (t) async {
    final stored = _stored();
    final h = await _pump(t, logs: [stored], editId: 5);
    expect(_text(t, 'Receipt #'), 'R-777');
    await _submit(t, button: 'Update');
    final call = h.saves.single;
    expect(call.editingId, 5);
    expect(call.gasLog.receiptNumber, 'R-777');
    expect(call.retained.map((r) => r.path), ['notes/5/receipt.pdf']);
    expect(call.removed, isEmpty);
    expect(find.text('Gas log updated'), findsOneWidget);
  });

  testWidgets('edit: clearing receipt # saves null', (t) async {
    final h = await _pump(t, logs: [_stored()], editId: 5);
    await t.enterText(_field('Receipt #'), '');
    await _submit(t, button: 'Update');
    expect(h.saves.single.gasLog.receiptNumber, isNull);
  });

  testWidgets('after save, learning afterSave is called with the memo', (
    t,
  ) async {
    final h = await _pump(t, outcomes: [_checked()]);
    await _scan(t);
    expect(h.repo.upserts, isEmpty);
    await _submit(t);
    expect(h.saves, hasLength(1));
    // afterSave with no matched profile learns a draft from the memo's OCR.
    expect(h.repo.upserts, hasLength(1));
    expect(h.repo.upserts.single.name, 'SHELL CANADA');
    expect(h.repo.upserts.single.fields.keys, contains(FuelField.total));
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('empty scan with text: message shown, Save still learns', (
    t,
  ) async {
    final h = await _pump(
      t,
      outcomes: [const ScanEmpty<FuelReceiptDraft>(ocr: _ocr)],
    );
    await _scan(t);
    expect(find.text("Couldn't read this receipt."), findsOneWidget);
    expect(_text(t, 'Fuel (L)'), isEmpty);
    await _clearSnack(t);
    await t.enterText(_field('Fuel (L)'), '40');
    await t.enterText(_field(r'Unit Price ($/L)'), '1.409');
    await t.enterText(_field(r'Total Price ($)'), '56.36');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Station Name'),
      'Esso Main St',
    );
    await t.pump();
    await _submit(t);
    expect(h.saves, hasLength(1));
    expect(h.repo.upserts, hasLength(1));
    expect(h.repo.upserts.single.name, 'SHELL CANADA');
    expect(h.repo.upserts.single.fields.keys, contains(FuelField.total));
  });

  testWidgets('a learning failure after save is not reported as a failure', (
    t,
  ) async {
    final h = await _pump(t, outcomes: [_checked()], learningThrows: true);
    await _scan(t);
    await _clearSnack(t);
    await _submit(t);
    expect(h.saves, hasLength(1));
    expect(find.text('Gas log created'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
  });

  group('real scan pipeline', () {
    testWidgets('on-device: the general reader fills the form', (t) async {
      await _pump(t, recognizer: _Recognizer(_petroLines));
      await _scan(t);
      expect(_text(t, 'Fuel (L)'), '40');
      expect(find.textContaining('Filled'), findsOneWidget);
    });

    testWidgets('provider: no profile, the AI reply fills the form',
        (t) async {
      final adapter = _FakeAdapter(_aiReply);
      final engines = _oneEngine();
      final client = LlmClient(
        settings: () async => engines,
        keys: _ConsentedKeys(),
        adapters: {WireFormat.openAiCompatible: adapter},
      );
      await _pump(
        t,
        mode: ReceiptExtractorMode.provider,
        engines: engines,
        recognizer: _Recognizer(_petroLines),
        llmClient: client,
      );
      await _scan(t);
      expect(adapter.calls, 1);
      expect(_text(t, 'Fuel (L)'), '40');
      expect(find.textContaining('Filled'), findsOneWidget);
    });
  });
}

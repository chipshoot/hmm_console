import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/picker/image_attachment_picker.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/core/data/attachments/scanner/document_scanner.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/automobile_records/data/repositories/insurance_repository.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/auto_insurance_policy.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/insurance_policy_form_screen.dart';
import 'package:hmm_console/features/automobile_records/states/insurance_policies_state.dart';
import 'package:hmm_console/features/automobile_records/states/insurance_renewal_service.dart';
import 'package:hmm_console/features/automobile_records/states/mutate_insurance_policy_state.dart';
import 'package:hmm_console/features/calendar/contract/i_calendar_repository.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/features/gas_log/data/repositories/automobile_repository.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:hmm_console/features/gas_log/states/automobiles_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _carVin = '1HGCM82633A004352';

InsuranceCardDraft _cardFor(String vin) => InsuranceCardDraft(
  source: DraftSource.onDeviceParser,
  insurer: 'Maple Mutual',
  policyNumber: 'MM-2',
  effectiveDate: DateTime(2027, 1, 15),
  expiryDate: DateTime(2028, 1, 15),
  vin: vin,
);

class _Pipeline implements ScanPipeline {
  _Pipeline(this.draft);
  final InsuranceCardDraft draft;
  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async =>
      ScanChecked(draft: draft, via: ReaderKind.onDevice) as ScanOutcome<D>;
}

class _Picker implements ImageByteSource {
  @override
  Future<PickedImageBytes?> pick(AttachmentPickSource source) async =>
      PickedImageBytes(
        bytes: Uint8List.fromList([1, 2, 3]),
        originalName: 'pink.jpg',
        contentType: 'image/jpeg',
      );
}

class _Scanner implements DocumentScanner {
  _Scanner({this.pages = const []});
  final List<PickedImageBytes> pages;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<PickedImageBytes>> scan() async => pages;
}

class _Vault implements IImageAttachmentPicker {
  _Vault({this.broken = false});
  final bool broken;
  @override
  Future<VaultRef> persistToVault({
    required int noteId,
    required Uint8List bytes,
    required String originalName,
    String? contentTypeHint,
    bool sensitive = false,
  }) async => broken
      ? throw StateError('vault unavailable')
      : VaultRef(
          path: 'notes/$noteId/$originalName',
          originalName: originalName,
          contentType: 'image/jpeg',
          byteSize: bytes.length,
        );
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _NoClient implements LlmClient {
  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) => throw UnimplementedError();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Mode extends DataModeNotifier {
  _Mode(this.mode);
  final DataMode mode;
  @override
  DataMode build() => mode;
}

class _Autos extends AutomobilesState {
  @override
  Future<List<Automobile>> build() async => [
    Automobile(
      id: 7,
      year: 2019,
      meterReading: 0,
      isActive: true,
      vin: _carVin,
    ),
  ];
}

class _Policies extends InsurancePoliciesState {
  _Policies(this.ps);
  final List<AutoInsurancePolicy> ps;
  @override
  Future<List<AutoInsurancePolicy>> build() async => ps;
}

class _Repo implements IInsuranceRepository {
  _Repo([this.policies = const []]);
  final List<AutoInsurancePolicy> policies;
  final created = <AutoInsurancePolicy>[];
  final updated = <AutoInsurancePolicy>[];
  final deleted = <int>[];
  @override
  Future<void> deletePolicy(int autoId, int id) async => deleted.add(id);
  @override
  Future<AutoInsurancePolicy> getPolicyById(int autoId, int id) async =>
      policies.firstWhere((p) => p.id == id);
  @override
  Future<AutoInsurancePolicy> createPolicy(
    int autoId,
    AutoInsurancePolicy p,
  ) async {
    created.add(p);
    return AutoInsurancePolicy(
      id: 11,
      automobileId: autoId,
      provider: p.provider,
      policyNumber: p.policyNumber,
      effectiveDate: p.effectiveDate,
      expiryDate: p.expiryDate,
      premium: p.premium,
      renewal: p.renewal,
    );
  }

  @override
  Future<void> updatePolicy(int autoId, int id, AutoInsurancePolicy p) async =>
      updated.add(p);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _CarRepo implements IAutomobileRepository {
  _CarRepo({this.broken = false});
  final bool broken;
  @override
  Future<Automobile> getAutomobileById(int id) async => broken
      ? throw StateError('car unavailable')
      : Automobile(id: id, year: 2019, meterReading: 0, isActive: true);
  @override
  Future<void> updateAutomobile(int id, Automobile a) async {}
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Calendar implements ICalendarRepository {
  @override
  Future<CalendarEvent?> getEvent(String id) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Future<_Repo> _mount(
  WidgetTester t, {
  String cardVin = _carVin,
  InsuranceCardDraft? card,
  DataMode mode = DataMode.local,
  bool keepCard = true,
  List<AutoInsurancePolicy> existing = const [],
  int? renewFromId,
  bool brokenVault = false,
  bool brokenCar = false,
  DocumentScanner? scanner,
}) async {
  SharedPreferences.setMockInitialValues({'docScan.keepCard': keepCard});
  t.view.physicalSize = const Size(390, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Repo(existing);
  // Like the app: the list screen has started the save state before the
  // form opens (its first settle is not a save).
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Consumer(
          builder: (_, ref, _) {
            ref.watch(mutateInsurancePolicyStateProvider);
            return const Scaffold(body: Text('list'));
          },
        ),
        routes: [
          GoRoute(
            path: 'form',
            builder: (_, _) => InsurancePolicyFormScreen(
              automobileId: 7,
              renewFromId: renewFromId,
            ),
          ),
        ],
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dataModeProvider.overrideWith(() => _Mode(mode)),
        automobilesStateProvider.overrideWith(_Autos.new),
        insurancePoliciesStateProvider.overrideWith(() => _Policies(existing)),
        insuranceRepositoryModeProvider.overrideWithValue(repo),
        insuranceRenewalServiceProvider.overrideWithValue(
          InsuranceRenewalService(
            insurance: () => repo,
            automobiles: () => _CarRepo(broken: brokenCar),
            calendar: _Calendar.new,
            isCloudApi: () => mode == DataMode.cloudApi,
          ),
        ),
        scanPipelineProvider.overrideWithValue(
          _Pipeline(card ?? _cardFor(cardVin)),
        ),
        insuranceCardTypeProvider.overrideWithValue(
          InsuranceCardType(_NoClient()),
        ),
        imageByteSourceProvider.overrideWithValue(_Picker()),
        if (scanner != null) documentScannerProvider.overrideWithValue(scanner),
        imageAttachmentPickerProvider.overrideWith(
          (ref) async => _Vault(broken: brokenVault),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  router.push('/form');
  await t.pumpAndSettle();
  return repo;
}

Future<void> _scan(WidgetTester t) async {
  await t.tap(find.byKey(const Key('policy-scan-card')));
  await t.pumpAndSettle();
  await t.tap(find.text('Take a photo'));
  await t.pumpAndSettle();
}

Future<void> _fillPremiumAndSave(WidgetTester t) async {
  await t.enterText(find.widgetWithText(TextFormField, 'Premium'), '1200');
  await t.tap(find.text('Add Policy'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('scanning fills the four fields', (t) async {
    await _mount(t);
    await _scan(t);
    expect(find.text('Filled 4 fields from the card'), findsOneWidget);
    expect(find.text('Maple Mutual'), findsOneWidget);
    expect(find.text('MM-2'), findsOneWidget);
    expect(find.byKey(const Key('policy-vin-warning')), findsNothing);
  });

  testWidgets('Keep card on: the photo is attached on save', (t) async {
    final repo = await _mount(t);
    await _scan(t);
    await _fillPremiumAndSave(t);
    expect(repo.updated.single.attachments.images, hasLength(1));
  });

  testWidgets('Keep card off: nothing is attached', (t) async {
    final repo = await _mount(t, keepCard: false);
    await _scan(t);
    await _fillPremiumAndSave(t);
    expect(repo.created, hasLength(1));
    expect(repo.updated, isEmpty);
  });

  testWidgets('a card for another car warns, and saving still works', (
    t,
  ) async {
    final repo = await _mount(t, cardVin: '2T3BFREV5KW123456', keepCard: false);
    await _scan(t);
    expect(find.byKey(const Key('policy-vin-warning')), findsOneWidget);
    await _fillPremiumAndSave(t);
    expect(repo.created, hasLength(1));
  });

  testWidgets('Cloud API mode has no Keep card switch', (t) async {
    await _mount(t, mode: DataMode.cloudApi);
    expect(find.byKey(const Key('policy-scan-card')), findsOneWidget);
    expect(find.byKey(const Key('policy-keep-card')), findsNothing);
  });

  testWidgets('a renewal with the card kept still links the old policy', (
    t,
  ) async {
    final old = AutoInsurancePolicy(
      id: 10,
      automobileId: 7,
      provider: 'Maple Mutual',
      policyNumber: 'MM-1',
      effectiveDate: DateTime(2026, 1, 15).toUtc(),
      expiryDate: DateTime(2027, 1, 15).toUtc(),
      premium: 1100,
      noteUuid: 'u-old',
    );
    final repo = await _mount(t, existing: [old], renewFromId: 10);
    await _scan(t);
    expect(find.text('MM-2'), findsOneWidget);
    await t.tap(find.text('Renew'));
    await t.pumpAndSettle();
    expect(repo.created.single.renewal!.fromUuid, 'u-old');
    final withCard = repo.updated.single;
    expect(withCard.attachments.images, hasLength(1));
    expect(withCard.renewal!.fromUuid, 'u-old');
  });

  final old = AutoInsurancePolicy(
    id: 10,
    automobileId: 7,
    provider: 'Maple Mutual',
    policyNumber: 'MM-1',
    effectiveDate: DateTime(2026, 1, 15).toUtc(),
    expiryDate: DateTime(2027, 1, 15).toUtc(),
    premium: 1100,
    noteUuid: 'u-old',
  );

  testWidgets('if the card photo cannot be stored, the renewal still '
      'counts once, with Undo', (t) async {
    final repo = await _mount(
      t,
      existing: [old],
      renewFromId: 10,
      brokenVault: true,
    );
    await _scan(t);
    await t.tap(find.text('Renew'));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
    expect(find.text('Policy renewed'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('if the rest of the renewal fails, the new term is removed', (
    t,
  ) async {
    final repo = await _mount(
      t,
      existing: [old],
      renewFromId: 10,
      keepCard: false,
      brokenCar: true,
    );
    await t.tap(find.text('Renew'));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
    expect(repo.deleted, [11]);
    expect(find.text("Couldn't renew the policy"), findsOneWidget);
  });

  testWidgets('renewing with a card that matches the form says it was read', (
    t,
  ) async {
    final same = InsuranceCardDraft(
      source: DraftSource.provider,
      insurer: 'Maple Mutual',
      policyNumber: 'MM-1',
      effectiveDate: DateTime(2027, 1, 15),
      expiryDate: DateTime(2028, 1, 15),
    );
    await _mount(t, existing: [old], renewFromId: 10, card: same);
    await _scan(t);
    expect(
      find.text(
        'Read the card: MM-1, expires Jan 15, 2028. '
        'The form already matches.',
      ),
      findsOneWidget,
    );
    expect(find.text("Couldn't read the card"), findsNothing);
  });

  testWidgets('a card with nothing readable says so', (t) async {
    await _mount(
      t,
      card: const InsuranceCardDraft(source: DraftSource.onDeviceParser),
    );
    await _scan(t);
    expect(find.text("Couldn't read the card"), findsOneWidget);
  });

  testWidgets('Take a photo uses the document scanner when there is one; '
      'the scanned card is what is kept', (t) async {
    final scanned = PickedImageBytes(
      bytes: Uint8List.fromList([9, 9, 9, 9, 9]),
      originalName: 'scan.jpg',
      contentType: 'image/jpeg',
    );
    final repo = await _mount(t, scanner: _Scanner(pages: [scanned]));
    await _scan(t);
    expect(find.text('Filled 4 fields from the card'), findsOneWidget);
    await _fillPremiumAndSave(t);
    expect(
      (repo.updated.single.attachments.images.single as VaultRef).byteSize,
      5,
    );
  });

  testWidgets('cancelling the document scanner changes nothing', (t) async {
    final repo = await _mount(t, scanner: _Scanner());
    await _scan(t);
    expect(find.text('Filled 4 fields from the card'), findsNothing);
    expect(find.text('MM-2'), findsNothing);
    expect(repo.created, isEmpty);
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings/data/syncable_settings_repository.dart';
import '../../settings/providers/settings_bus_provider.dart';
import '../data/cards/contact_code_scanner.dart';
import '../data/fuel_learning_service.dart';
import '../domain/ids/driver_licence_type.dart';
import '../domain/ids/health_card_type.dart';
import '../domain/insurance/insurance_card_type.dart';
import '../domain/cards/business_card_type.dart';
import '../data/prefs_profile_usage_store.dart';
import '../data/prefs_scan_profile_repository.dart';
import '../domain/profiles/scan_profile.dart';
import '../domain/profiles/scan_profile_repository.dart';

import '../data/mlkit_text_recognizer.dart';
import '../domain/ocr_text.dart';
import '../../../core/llm/llm_client.dart';
import '../domain/receipts/fuel/fuel_receipt_type.dart';
import '../domain/receipts/service/service_receipt_type.dart';
import '../domain/scan_pipeline.dart';
import 'receipt_extractor_providers.dart';

final textRecognizerProvider = Provider<TextRecognizer>(
  (_) => MlKitTextRecognizer(),
);

final _docScanPrefsProvider = FutureProvider<SharedPreferences>(
  (_) => SharedPreferences.getInstance(),
);

/// Per-device counters (never synced).
final profileUsageStoreProvider = FutureProvider<ProfileUsageStore>(
  (ref) async =>
      PrefsProfileUsageStore(await ref.watch(_docScanPrefsProvider.future)),
);

/// Synced store profiles; `changes` is the settings bus (a sync pull ticks it).
final scanProfileRepositoryProvider = FutureProvider<ScanProfileRepository>((
  ref,
) async {
  final controller = StreamController<void>.broadcast();
  ref.listen<int>(settingsBusProvider, (_, _) => controller.add(null));
  ref.onDispose(controller.close);
  final prefs = await ref.watch(_docScanPrefsProvider.future);
  final usage = await ref.watch(profileUsageStoreProvider.future);
  return PrefsScanProfileRepository(
    prefs: prefs,
    usage: usage,
    bumpLastModified: () =>
        ref.read(syncableSettingsRepositoryProvider).bumpLastModified(),
    changes: controller.stream,
  );
});

final scanProfilesProvider = StreamProvider.family<List<ScanProfile>, String>((
  ref,
  docType,
) async* {
  final repo = await ref.watch(scanProfileRepositoryProvider.future);
  yield* repo.watch(docType);
});

final scanPipelineProvider = Provider<ScanPipeline>(
  (ref) => DefaultScanPipeline(
    recognizer: ref.watch(textRecognizerProvider),
    mode: () => ref.read(receiptExtractorModeProvider),
    profiles: (docType) async => (await ref.read(
      scanProfileRepositoryProvider.future,
    )).forDocType(docType),
    usage: () async => (await ref.read(profileUsageStoreProvider.future)).all(),
  ),
);

final serviceReceiptTypeProvider = Provider<ServiceReceiptType>(
  (ref) => ServiceReceiptType(
    ref.watch(receiptExtractorProvider),
    ref.watch(receiptExtractorModeProvider),
  ),
);

/// Business cards read with the Chinese model (it also reads Latin), so
/// receipts keep the lighter Latin one.
final cardTextRecognizerProvider = Provider<TextRecognizer>(
  (_) => const MlKitTextRecognizer(script: mlkit.TextRecognitionScript.chinese),
);

final cardScanPipelineProvider = Provider<ScanPipeline>(
  (ref) => DefaultScanPipeline(
    recognizer: ref.watch(cardTextRecognizerProvider),
    mode: () => ref.read(receiptExtractorModeProvider),
  ),
);

final contactCodeScannerProvider = Provider<ContactCodeScanner>(
  (_) => const MlKitContactCodeScanner(),
);

final businessCardTypeProvider = Provider<BusinessCardType>(
  (ref) => BusinessCardType(
    ref.watch(llmClientProvider),
    ref.watch(contactCodeScannerProvider),
  ),
);

/// Pink slips; scanned through [scanPipelineProvider] (Latin text).
final insuranceCardTypeProvider = Provider<InsuranceCardType>(
  (ref) => InsuranceCardType(ref.watch(llmClientProvider)),
);

/// Health cards: read on the phone only (sensitive, never AI); scanned
/// through [scanPipelineProvider] (Latin text).
final driverLicenceTypeProvider = Provider<DriverLicenceType>(
  (_) => const DriverLicenceType(),
);

final healthCardTypeProvider = Provider<HealthCardType>(
  (_) => const HealthCardType(),
);

final fuelReceiptTypeProvider = Provider<FuelReceiptType>(
  (ref) => FuelReceiptType(ref.watch(llmClientProvider)),
);

final fuelLearningServiceProvider = FutureProvider<FuelLearningService>(
  (ref) async => FuelLearningService(
    await ref.watch(scanProfileRepositoryProvider.future),
    await ref.watch(profileUsageStoreProvider.future),
  ),
);

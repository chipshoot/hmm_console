import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/auth_change_provider.dart';
import '../../../core/llm/engines/engine_selector.dart';
import '../../../core/llm/engines/llm_engine_registry.dart';
import '../../../core/llm/llm_client.dart';
import '../../../core/network/api_client.dart';
import '../../../core/settings/settings_controller.dart';
import '../data/api_llm_extractor.dart';
import '../data/llm_receipt_extractor.dart';
import '../data/on_device_ocr_extractor.dart';
import '../domain/receipts/service/receipt_draft.dart';
import '../domain/receipts/service/receipt_extractor.dart';

/// Hmm cloud AI runs on the Hmm server's AI account, so only users signed in
/// to a Hmm account get it, in any data mode. Free users without their own
/// AI key use no AI at all. Who may use it is to be revisited (owner,
/// 2026-11-28): no paid plan exists yet.
final receiptCloudAiAvailableProvider = Provider<bool>(
  (ref) => ref.watch(routerAuthStateProvider).value == true,
);

/// User preference: which extractor to use. Value + persistence live in the
/// unified SettingsController.
class ReceiptExtractorModeNotifier extends Notifier<ReceiptExtractorMode> {
  @override
  ReceiptExtractorMode build() {
    final stored =
        ref.watch(settingsProvider).value?.receiptExtractorMode ??
        ReceiptExtractorMode.onDevice;
    // The stored choice is kept, so it returns on signing in again.
    return stored == ReceiptExtractorMode.cloudAi &&
            !ref.watch(receiptCloudAiAvailableProvider)
        ? ReceiptExtractorMode.onDevice
        : stored;
  }

  Future<void> setMode(ReceiptExtractorMode mode) =>
      ref.read(settingsProvider.notifier).setReceiptExtractorMode(mode);
}

final receiptExtractorModeProvider =
    NotifierProvider<ReceiptExtractorModeNotifier, ReceiptExtractorMode>(
      ReceiptExtractorModeNotifier.new,
    );

/// The extractor for the active mode: on-device OCR, or the backend Claude
/// vision endpoint for Cloud AI.
final receiptExtractorProvider = Provider<ReceiptExtractor>((ref) {
  final mode = ref.watch(receiptExtractorModeProvider);
  return switch (mode) {
    ReceiptExtractorMode.onDevice => OnDeviceOcrExtractor(),
    ReceiptExtractorMode.cloudAi => ApiLlmExtractor(
      ref.watch(apiClientProvider),
    ),
    ReceiptExtractorMode.provider => LlmReceiptExtractor(
      ref.watch(llmClientProvider),
    ),
  };
});

/// Whether the PDF scan option is available: Hmm cloud AI reads PDFs; the
/// user's own provider only when the engine chosen for `receipts` does.
bool receiptPdfSupported(ReceiptExtractorMode mode, LlmEngineSettings s) =>
    switch (mode) {
      ReceiptExtractorMode.onDevice => false,
      ReceiptExtractorMode.cloudAi => true,
      ReceiptExtractorMode.provider =>
        selectEngine(s, purpose: 'receipts')?.capabilities.pdf ?? false,
    };

/// Whether the gas log form offers PDF: only the user's own provider, and only
/// when the engine chosen for `receipts` reads PDFs. In cloudAi fuel is read
/// by profiles only (no server fuel schema), and nothing reads a PDF on the
/// device.
bool fuelPdfSupported(ReceiptExtractorMode mode, LlmEngineSettings s) =>
    mode == ReceiptExtractorMode.provider &&
    (selectEngine(s, purpose: 'receipts')?.capabilities.pdf ?? false);

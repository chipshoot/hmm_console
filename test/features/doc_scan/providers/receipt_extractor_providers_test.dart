import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/engines/engine_presets.dart';
import 'package:hmm_console/core/llm/engines/llm_engine.dart';
import 'package:hmm_console/core/llm/engines/llm_engine_registry.dart';
import 'package:hmm_console/features/doc_scan/data/llm_receipt_extractor.dart';
import 'package:hmm_console/core/navigation/auth_change_provider.dart';
import 'package:hmm_console/core/network/api_client.dart';
import 'package:hmm_console/features/doc_scan/data/api_llm_extractor.dart';
import 'package:hmm_console/features/doc_scan/data/on_device_ocr_extractor.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/core/settings/settings_controller.dart';
import 'package:hmm_console/features/doc_scan/providers/receipt_extractor_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _signedIn = [receiptCloudAiAvailableProvider.overrideWithValue(true)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Hmm cloud AI is for signed-in Hmm accounts only', () {
    for (final signedIn in [false, true]) {
      test('a stored Hmm cloud AI choice, signed in: $signedIn', () async {
        SharedPreferences.setMockInitialValues({
          'receipt_extractor_mode': 'cloudAi',
          'data_mode': 'cloudStorage',
        });
        final c = ProviderContainer(
          overrides: [
            routerAuthStateProvider.overrideWith((_) => Stream.value(signedIn)),
          ],
        );
        addTearDown(c.dispose);
        c.listen(routerAuthStateProvider, (_, _) {});
        await c.read(settingsProvider.future);
        await c.read(routerAuthStateProvider.future);
        expect(c.read(receiptCloudAiAvailableProvider), signedIn);
        expect(
          c.read(receiptExtractorModeProvider),
          signedIn
              ? ReceiptExtractorMode.cloudAi
              : ReceiptExtractorMode.onDevice,
        );
      });
    }
  });

  test('defaults to onDevice and returns the on-device extractor', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(overrides: _signedIn);
    addTearDown(c.dispose);
    expect(c.read(receiptExtractorModeProvider), ReceiptExtractorMode.onDevice);
    expect(c.read(receiptExtractorProvider), isA<OnDeviceOcrExtractor>());
  });

  test('setMode persists the choice', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(overrides: _signedIn);
    addTearDown(c.dispose);
    await c.read(settingsProvider.future);
    await c
        .read(receiptExtractorModeProvider.notifier)
        .setMode(ReceiptExtractorMode.cloudAi);
    expect(c.read(receiptExtractorModeProvider), ReceiptExtractorMode.cloudAi);

    // Persisted in the settings blob: a fresh container observes it.
    final c2 = ProviderContainer(overrides: _signedIn);
    addTearDown(c2.dispose);
    await c2.read(settingsProvider.future);
    expect(c2.read(receiptExtractorModeProvider), ReceiptExtractorMode.cloudAi);
  });

  test('cloudAi mode returns the API extractor', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(Dio())),
        ..._signedIn,
      ],
    );
    addTearDown(c.dispose);
    await c.read(settingsProvider.future);
    await c
        .read(receiptExtractorModeProvider.notifier)
        .setMode(ReceiptExtractorMode.cloudAi);
    expect(c.read(receiptExtractorProvider), isA<ApiLlmExtractor>());
  });

  test('loads a persisted mode on build', () async {
    SharedPreferences.setMockInitialValues({
      'receipt_extractor_mode': 'cloudAi',
    });
    final c = ProviderContainer(overrides: _signedIn);
    addTearDown(c.dispose);
    c.read(receiptExtractorModeProvider); // trigger build + async load
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.read(receiptExtractorModeProvider), ReceiptExtractorMode.cloudAi);
  });

  test('provider mode returns the LLM extractor', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(overrides: _signedIn);
    addTearDown(c.dispose);
    await c
        .read(receiptExtractorModeProvider.notifier)
        .setMode(ReceiptExtractorMode.provider);
    expect(c.read(receiptExtractorProvider), isA<LlmReceiptExtractor>());
  });

  group('receiptPdfSupported', () {
    LlmEngine eng(bool pdf) =>
        presetEngine(
          LlmEngineKind.openai,
          id: 'a',
          label: 'A',
          model: 'm',
        ).copyWith(
          capabilities: LlmCapabilities(
            vision: true,
            pdf: pdf,
            streaming: true,
            structuredOutput: StructuredOutput.native,
          ),
        );

    test('cloudAi always, onDevice never', () {
      const s = LlmEngineSettings(engines: [], defaultId: null, routes: {});
      expect(receiptPdfSupported(ReceiptExtractorMode.cloudAi, s), isTrue);
      expect(receiptPdfSupported(ReceiptExtractorMode.onDevice, s), isFalse);
    });

    test('provider only when the receipts engine has pdf', () {
      LlmEngineSettings with_(bool pdf) => LlmEngineSettings(
        engines: [eng(pdf)],
        defaultId: 'a',
        routes: const {},
      );
      expect(
        receiptPdfSupported(ReceiptExtractorMode.provider, with_(true)),
        isTrue,
      );
      expect(
        receiptPdfSupported(ReceiptExtractorMode.provider, with_(false)),
        isFalse,
      );
      expect(
        receiptPdfSupported(
          ReceiptExtractorMode.provider,
          LlmEngineSettings.empty,
        ),
        isFalse,
      );
    });
  });

  group('fuelPdfSupported', () {
    LlmEngineSettings withPdf(bool pdf) => LlmEngineSettings(
      engines: [
        presetEngine(
          LlmEngineKind.openai,
          id: 'a',
          label: 'A',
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

    test('onDevice never, even with a PDF-capable engine', () {
      expect(
        fuelPdfSupported(ReceiptExtractorMode.onDevice, withPdf(true)),
        isFalse,
      );
    });

    test('cloudAi never: fuel is read by profiles only there', () {
      expect(
        fuelPdfSupported(ReceiptExtractorMode.cloudAi, withPdf(true)),
        isFalse,
      );
      expect(
        fuelPdfSupported(ReceiptExtractorMode.cloudAi, LlmEngineSettings.empty),
        isFalse,
      );
    });

    test('provider only when the receipts engine has pdf', () {
      expect(
        fuelPdfSupported(ReceiptExtractorMode.provider, withPdf(true)),
        isTrue,
      );
      expect(
        fuelPdfSupported(ReceiptExtractorMode.provider, withPdf(false)),
        isFalse,
      );
      expect(
        fuelPdfSupported(
          ReceiptExtractorMode.provider,
          LlmEngineSettings.empty,
        ),
        isFalse,
      );
    });
  });
}

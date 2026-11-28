import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/engines/engine_presets.dart';
import 'package:hmm_console/core/llm/engines/llm_engine.dart';
import 'package:hmm_console/core/llm/engines/llm_engine_registry.dart';
import 'package:hmm_console/core/llm/llm_key_store.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/presentation/run_scan_with_consent.dart';
import 'package:hmm_console/core/llm/ui/llm_error_message.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _EngineStub extends LlmEngineSettingsNotifier {
  _EngineStub(this.s);
  final LlmEngineSettings s;
  @override
  Future<void> get ready => Future.value();
  @override
  LlmEngineSettings build() => s;
}

class _Keys extends LlmKeyStore {
  final consent = <String, String>{};
  @override
  Future<void> setConsent(String id, String host) async => consent[id] = host;
  @override
  Future<bool> hasConsent(String id, String host) async => consent[id] == host;
}

final _settings = LlmEngineSettings(
  engines: [
    presetEngine(LlmEngineKind.openai, id: 'a', label: 'MyAI', model: 'm'),
  ],
  defaultId: 'a',
  routes: const {},
);

const _draft = ReceiptDraft(
  source: ReceiptExtractorMode.provider,
  shopName: 'Joe Auto',
);

Future<({Future<ScanAttempt<ReceiptDraft>?> Function() go, _Keys keys})> _pump(
  WidgetTester t,
  Future<ScanOutcome<ReceiptDraft>> Function() run, {
  LlmEngineSettings? settings,
}) async {
  final keys = _Keys();
  late BuildContext ctx;
  late WidgetRef wref;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        llmEngineSettingsProvider.overrideWith(
          () => _EngineStub(settings ?? _settings),
        ),
        llmKeyStoreProvider.overrideWithValue(keys),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Consumer(
          builder: (c, r, _) {
            ctx = c;
            wref = r;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return (
    go: () => runScanWithConsent<ReceiptDraft>(ctx, wref, run),
    keys: keys,
  );
}

void main() {
  testWidgets('consent required → sheet → accept → retried once → outcome', (
    t,
  ) async {
    var calls = 0;
    final h = await _pump(t, () async {
      calls++;
      if (calls == 1) throw const LlmConsentRequired();
      return const ScanChecked<ReceiptDraft>(draft: _draft, via: ReaderKind.ai);
    });
    final f = h.go();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    final r = await f;
    expect(calls, 2);
    expect(h.keys.consent, {'a': 'api.openai.com'});
    expect(r, isA<ScanAttemptOutcome<ReceiptDraft>>());
    expect(
      ((r! as ScanAttemptOutcome<ReceiptDraft>).outcome
              as ScanChecked<ReceiptDraft>)
          .draft,
      same(_draft),
    );
  });

  testWidgets('consent declined → null, run called once', (t) async {
    var calls = 0;
    final h = await _pump(t, () async {
      calls++;
      throw const LlmConsentRequired();
    });
    final f = h.go();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await f, isNull);
    expect(calls, 1);
  });

  testWidgets('second consent request → message, no third attempt', (t) async {
    var calls = 0;
    final h = await _pump(t, () async {
      calls++;
      throw const LlmConsentRequired();
    });
    final f = h.go();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    final r = await f;
    expect(
      (r! as ScanAttemptMessage<ReceiptDraft>).message,
      contains('AI permission was not saved'),
    );
    expect(calls, 2);
  });

  testWidgets('other LlmException → ScanAttemptMessage with llmErrorMessage', (
    t,
  ) async {
    const e = LlmKeyMissing();
    final h = await _pump(t, () async => throw e);
    final r = await h.go();
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(SizedBox)));
    expect(r, isA<ScanAttemptMessage<ReceiptDraft>>());
    expect(
      (r! as ScanAttemptMessage<ReceiptDraft>).message,
      llmErrorMessage(e, l),
    );
  });

  testWidgets('ReceiptExtractionException → ScanAttemptMessage(e.message)', (
    t,
  ) async {
    final h = await _pump(
      t,
      () async => throw const ReceiptExtractionException('bad scan'),
    );
    final r = await h.go();
    expect((r! as ScanAttemptMessage<ReceiptDraft>).message, 'bad scan');
  });

  testWidgets('other errors → generic message', (t) async {
    final h = await _pump(t, () async => throw StateError('x'));
    final r = await h.go();
    expect(
      (r! as ScanAttemptMessage<ReceiptDraft>).message,
      startsWith('Could not scan the receipt: '),
    );
  });

  testWidgets('no engine selected → message, no sheet', (t) async {
    var calls = 0;
    final h = await _pump(t, () async {
      calls++;
      throw const LlmConsentRequired();
    }, settings: LlmEngineSettings.empty);
    final r = await h.go();
    expect(
      (r! as ScanAttemptMessage<ReceiptDraft>).message,
      contains('no AI provider is set up'),
    );
    expect(calls, 1);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('unmounted before consent is needed → null, no exception', (
    t,
  ) async {
    final gate = Completer<void>();
    final h = await _pump(t, () async {
      await gate.future;
      throw const LlmConsentRequired();
    });
    final f = h.go();
    await t.pumpWidget(const SizedBox());
    gate.complete();
    expect(await f, isNull);
    expect(t.takeException(), isNull);
  });
}

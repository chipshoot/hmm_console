import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/adapters/llm_adapter.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/engines/llm_engine.dart';
import 'package:hmm_console/core/llm/engines/llm_engine_registry.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/core/llm/llm_key_store.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/driver_licence_type.dart';

class _Keys extends LlmKeyStore {
  _Keys();
  @override
  Future<String?> readKey(String id) async => 'sk';
  @override
  Future<void> sweepOrphans(Set<String> liveIds) async {}
  @override
  Future<bool> hasConsent(String id, String host) async => true;
}

class _Transport implements LlmAdapter {
  _Transport(this.format);
  @override
  final WireFormat format;
  int requests = 0;
  @override
  Future<LlmResponse> complete(
    LlmEngine engine,
    String? key,
    LlmRequest request, {
    required String model,
    CancelToken? cancel,
  }) async {
    requests++;
    return const LlmResponse(text: '{}', stopReason: LlmStopReason.end);
  }

  @override
  Stream<LlmEvent> stream(
    LlmEngine engine,
    String? key,
    LlmRequest request, {
    required String model,
    CancelToken? cancel,
  }) {
    requests++;
    return const Stream.empty();
  }
}

LlmEngine _engine(String id, LlmEngineKind kind) => LlmEngine(
  id: id,
  label: id,
  kind: kind,
  baseUrl: 'https://x',
  defaultModel: 'm',
  requiresKey: true,
  capabilities: const LlmCapabilities(
    vision: true,
    pdf: true,
    streaming: true,
    structuredOutput: StructuredOutput.native,
  ),
);

void main() {
  test('DriverLicenceType declares never + sensitive', () {
    const t = DriverLicenceType();
    expect(t.aiPolicy, DocAiPolicy.never);
    expect(t.sensitiveImages, isTrue);
  });

  for (final kind in [
    LlmEngineKind.anthropic,
    LlmEngineKind.openai,
    LlmEngineKind.custom,
  ]) {
    test('sensitive request refused for $kind engine, zero requests', () async {
      final openai = _Transport(WireFormat.openAiCompatible);
      final anthropic = _Transport(WireFormat.anthropic);
      final client = LlmClient(
        settings: () async => LlmEngineSettings(
          engines: [_engine('e', kind)],
          defaultId: 'e',
          routes: const {'receipts': 'e'},
        ),
        keys: _Keys(),
        adapters: {
          WireFormat.openAiCompatible: openai,
          WireFormat.anthropic: anthropic,
        },
        delay: (_) async {},
      );
      final req = LlmRequest(
        messages: [LlmMessage.user('licence')],
        containsSensitive: true,
      );
      await expectLater(
        client.complete(req, purpose: 'receipts'),
        throwsA(isA<LlmSensitiveRefused>()),
      );
      await expectLater(
        client.stream(req, purpose: 'receipts').toList(),
        throwsA(isA<LlmSensitiveRefused>()),
      );
      expect(openai.requests + anthropic.requests, 0);
    });
  }
}

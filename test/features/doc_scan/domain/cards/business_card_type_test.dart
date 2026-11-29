import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/doc_scan/data/cards/card_parser_reader.dart';
import 'package:hmm_console/features/doc_scan/data/cards/contact_code_scanner.dart';
import 'package:hmm_console/features/doc_scan/data/cards/llm_card_reader.dart';
import 'package:hmm_console/features/doc_scan/data/cards/qr_card_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';

class _Client implements LlmClient {
  int calls = 0;
  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) async {
    calls++;
    return const LlmResponse(
      text: '{}',
      json: {},
      stopReason: LlmStopReason.end,
    );
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Scanner implements ContactCodeScanner {
  _Scanner(this.result);
  final BusinessCardDraft? result;
  @override
  Future<BusinessCardDraft?> scan(ScanInput input) async => result;
}

class _Ocr implements TextRecognizer {
  _Ocr(this.lines);
  final List<String> lines;
  @override
  Future<OcrText?> recognize(ScanInput input) async =>
      lines.isEmpty ? null : OcrText.fromRaw(lines.join('\n'));
}

final _input = ScanInput(bytes: Uint8List(4), contentType: 'image/jpeg');

ReadContext _ctx(ReceiptExtractorMode m) =>
    ReadContext.memoised(mode: m, ocr: () async => null);

void main() {
  test('readers by mode', () {
    final type = BusinessCardType(_Client(), _Scanner(null));
    List<Type> kinds(ReceiptExtractorMode m) => [
      for (final r in type.readers(_ctx(m))) r.runtimeType,
    ];
    expect(kinds(ReceiptExtractorMode.onDevice), [
      QrCardReader,
      CardParserReader,
    ]);
    expect(kinds(ReceiptExtractorMode.provider), [
      QrCardReader,
      LlmCardReader,
      CardParserReader,
    ]);
    expect(kinds(ReceiptExtractorMode.cloudAi), [
      QrCardReader,
      CardParserReader,
    ]);
    for (final m in [
      ReceiptExtractorMode.onDevice,
      ReceiptExtractorMode.cloudAi,
    ]) {
      expect(
        type.readers(_ctx(m)).any((r) => r.kind == ReaderKind.ai),
        isFalse,
      );
    }
  });

  test('type facts', () {
    final type = BusinessCardType(_Client(), _Scanner(null));
    expect(type.id, 'businessCard');
    expect(type.pagePlan.maxPages, 2);
    expect(type.sensitiveImages, isFalse);
    expect(type.aiPolicy, DocAiPolicy.allowed);
  });

  test('a passing QR code wins; AI is not called', () async {
    final client = _Client();
    final type = BusinessCardType(
      client,
      _Scanner(
        const BusinessCardDraft(
          source: DraftSource.machineReadable,
          fullName: 'Bob Lee',
          emails: ['bob@acme.com'],
        ),
      ),
    );
    final pipeline = DefaultScanPipeline(
      recognizer: _Ocr(const []),
      mode: () => ReceiptExtractorMode.provider,
    );
    final out = await pipeline.run(type, _input);
    expect(out, isA<ScanChecked<BusinessCardDraft>>());
    expect((out as ScanChecked<BusinessCardDraft>).draft.fullName, 'Bob Lee');
    expect(client.calls, 0);
  });

  test('a phone reading that fails the check is unchecked', () async {
    final type = BusinessCardType(_Client(), _Scanner(null));
    final pipeline = DefaultScanPipeline(
      recognizer: _Ocr(const ['Bob Lee']),
      mode: () => ReceiptExtractorMode.onDevice,
    );
    final out = await pipeline.run(type, _input);
    expect(out, isA<ScanUnchecked<BusinessCardDraft>>());
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/extractor_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_extractor.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/service_receipt_type.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';

class _Extractor implements ReceiptExtractor {
  _Extractor(this.draft, {this.error});
  final ReceiptDraft draft;
  final Object? error;
  @override
  Future<ReceiptDraft> extract(ReceiptInput input) async {
    if (error != null) throw error!;
    return draft;
  }
}

class _NoOcr implements TextRecognizer {
  @override
  Future<OcrText?> recognize(ScanInput input) async => null;
}

final _input = ScanInput(
  bytes: Uint8List.fromList([1]),
  contentType: 'image/png',
);

ReadContext _ctx() => ReadContext.memoised(
  mode: ReceiptExtractorMode.onDevice,
  ocr: () async => null,
);

const _draft = ReceiptDraft(
  source: ReceiptExtractorMode.provider,
  shopName: 'Joe Auto',
);

void main() {
  final fake = _Extractor(_draft);

  test('exactly one reader, kind follows mode', () {
    final c = _ctx();
    expect(
      ServiceReceiptType(
        fake,
        ReceiptExtractorMode.onDevice,
      ).readers(c).single.kind,
      ReaderKind.onDevice,
    );
    expect(
      ServiceReceiptType(
        fake,
        ReceiptExtractorMode.provider,
      ).readers(c).single.kind,
      ReaderKind.ai,
    );
    expect(
      ServiceReceiptType(
        fake,
        ReceiptExtractorMode.cloudAi,
      ).readers(c).single.kind,
      ReaderKind.ai,
    );
  });

  test('static facts', () {
    final t = ServiceReceiptType(fake, ReceiptExtractorMode.onDevice);
    expect(t.id, 'serviceReceipt');
    expect(t.pagePlan.minPages, 1);
    expect(t.sensitiveImages, isFalse);
    expect(t.aiPolicy, DocAiPolicy.allowed);
    expect(t.check(_draft).passed, isTrue);
    expect(
      identical(
        t.merge(
          _draft,
          const ReceiptDraft(source: ReceiptExtractorMode.onDevice),
        ),
        _draft,
      ),
      isTrue,
    );
  });

  test(
    'pipeline returns the extractor draft unchanged as ScanChecked',
    () async {
      final p = DefaultScanPipeline(
        recognizer: _NoOcr(),
        mode: () => ReceiptExtractorMode.provider,
      );
      final o = await p.run(
        ServiceReceiptType(fake, ReceiptExtractorMode.provider),
        _input,
      );
      expect(o, isA<ScanChecked<ReceiptDraft>>());
      expect(identical((o as ScanChecked<ReceiptDraft>).draft, _draft), isTrue);
    },
  );

  test('an empty draft yields ScanEmpty', () async {
    final p = DefaultScanPipeline(
      recognizer: _NoOcr(),
      mode: () => ReceiptExtractorMode.provider,
    );
    final o = await p.run(
      ServiceReceiptType(
        _Extractor(const ReceiptDraft(source: ReceiptExtractorMode.provider)),
        ReceiptExtractorMode.provider,
      ),
      _input,
    );
    expect(o, isA<ScanEmpty<ReceiptDraft>>());
  });

  test('ReceiptExtractionException propagates from the pipeline', () async {
    final p = DefaultScanPipeline(
      recognizer: _NoOcr(),
      mode: () => ReceiptExtractorMode.provider,
    );
    expect(
      p.run(
        ServiceReceiptType(
          _Extractor(_draft, error: const ReceiptExtractionException('boom')),
          ReceiptExtractorMode.provider,
        ),
        _input,
      ),
      throwsA(isA<ReceiptExtractionException>()),
    );
  });

  test('ExtractorReader passes the draft through', () async {
    final r = ExtractorReader(fake, ReaderKind.ai);
    expect(identical(await r.read(_input, _ctx()), _draft), isTrue);
  });
}

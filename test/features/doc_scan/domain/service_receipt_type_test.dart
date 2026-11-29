import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/line_item_type.dart';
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

class _CountingOcr implements TextRecognizer {
  _CountingOcr(this.text);
  final OcrText text;
  int calls = 0;
  @override
  Future<OcrText?> recognize(ScanInput input) async {
    calls++;
    return text;
  }
}

const _shopText = OcrText([
  'JOE AUTO',
  '2026/11/16',
  'Oil change 100.00',
  'HST 13.00',
  'TOTAL 113.00',
]);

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

  test('readers by mode: AI first, then the phone parser', () {
    final c = _ctx();
    List<Object> shape(ReceiptExtractorMode m) => [
      for (final r in ServiceReceiptType(fake, m).readers(c))
        '${r.runtimeType}:${r.kind.name}',
    ];
    expect(shape(ReceiptExtractorMode.onDevice), [
      'GeneralServiceParserReader:onDevice',
    ]);
    for (final m in [
      ReceiptExtractorMode.provider,
      ReceiptExtractorMode.cloudAi,
    ]) {
      expect(shape(m), [
        'ExtractorReader:ai',
        'GeneralServiceParserReader:onDevice',
      ]);
    }
  });

  test('static facts', () {
    final t = ServiceReceiptType(fake, ReceiptExtractorMode.onDevice);
    expect(t.id, 'serviceReceipt');
    expect(t.pagePlan.minPages, 1);
    expect(t.sensitiveImages, isFalse);
    expect(t.aiPolicy, DocAiPolicy.allowed);
  });

  group('check', () {
    final t = ServiceReceiptType(fake, ReceiptExtractorMode.provider);
    ReceiptLineItem item(double? amount, {double? unit, int qty = 1}) =>
        ReceiptLineItem(
          type: LineItemType.part,
          name: 'x',
          quantity: qty,
          unitCost: unit,
          amount: amount,
        );

    test('no total fails', () {
      expect(t.check(_draft).passed, isFalse);
    });
    test('items plus tax adding up to the total pass', () {
      expect(
        t
            .check(
              ReceiptDraft(
                source: ReceiptExtractorMode.provider,
                lineItems: [item(60), item(null, unit: 10, qty: 4)],
                tax: 13,
                total: 113,
              ),
            )
            .passed,
        isTrue,
      );
    });
    test('items that do not add up fail', () {
      final c = t.check(
        ReceiptDraft(
          source: ReceiptExtractorMode.provider,
          lineItems: [item(60)],
          tax: 13,
          total: 113,
        ),
      );
      expect(c.passed, isFalse);
      expect(c.problems, ['itemsDontAddUp']);
    });
    test('a total with no priced items passes (nothing to check)', () {
      expect(
        t
            .check(
              ReceiptDraft(
                source: ReceiptExtractorMode.onDevice,
                lineItems: [item(null)],
                total: 50,
              ),
            )
            .passed,
        isTrue,
      );
    });
  });

  test('merge: primary fields win, fallback fills the gaps', () {
    final t = ServiceReceiptType(fake, ReceiptExtractorMode.provider);
    final items = [
      const ReceiptLineItem(type: LineItemType.labour, name: 'Labour'),
    ];
    final m = t.merge(
      const ReceiptDraft(
        source: ReceiptExtractorMode.onDevice,
        shopName: 'JOE AUTO',
        total: 113,
      ),
      ReceiptDraft(
        source: ReceiptExtractorMode.provider,
        shopName: 'Joe Auto',
        date: DateTime(2026, 11, 16),
        odometer: 120000,
        lineItems: items,
        tax: 13,
        total: 110,
        currency: 'CAD',
      ),
    );
    expect(m.source, ReceiptExtractorMode.onDevice);
    expect(m.shopName, 'JOE AUTO');
    expect(m.total, 113);
    expect(m.date, DateTime(2026, 11, 16));
    expect(m.odometer, 120000);
    expect(m.tax, 13);
    expect(m.currency, 'CAD');
    expect(m.lineItems, items);
  });

  group('pipeline fallback', () {
    DefaultScanPipeline pipeline(_CountingOcr ocr) => DefaultScanPipeline(
      recognizer: ocr,
      mode: () => ReceiptExtractorMode.provider,
    );

    test('an AI reply that adds up wins and the phone never reads', () async {
      final ocr = _CountingOcr(_shopText);
      final ai = ReceiptDraft(
        source: ReceiptExtractorMode.provider,
        shopName: 'Joe Auto',
        lineItems: const [
          ReceiptLineItem(type: LineItemType.part, name: 'Oil', amount: 100),
        ],
        tax: 13,
        total: 113,
      );
      final o = await pipeline(ocr).run(
        ServiceReceiptType(_Extractor(ai), ReceiptExtractorMode.provider),
        _input,
      );
      expect((o as ScanChecked<ReceiptDraft>).draft, same(ai));
      expect(ocr.calls, 0);
    });

    test('an empty AI reply falls to the phone parser', () async {
      final o = await pipeline(_CountingOcr(_shopText)).run(
        ServiceReceiptType(
          _Extractor(const ReceiptDraft(source: ReceiptExtractorMode.provider)),
          ReceiptExtractorMode.provider,
        ),
        _input,
      );
      final d = (o as ScanChecked<ReceiptDraft>).draft;
      expect(d.source, ReceiptExtractorMode.onDevice);
      expect(d.total, 113.0);
      expect(d.date, DateTime(2026, 11, 16));
    });

    test(
      'an AI reply that does not add up keeps its items, phone total',
      () async {
        final o = await pipeline(_CountingOcr(_shopText)).run(
          ServiceReceiptType(
            _Extractor(
              const ReceiptDraft(
                source: ReceiptExtractorMode.provider,
                lineItems: [
                  ReceiptLineItem(
                    type: LineItemType.part,
                    name: 'Oil',
                    amount: 90,
                  ),
                ],
                total: 999,
              ),
            ),
            ReceiptExtractorMode.provider,
          ),
          _input,
        );
        final d = (o as ScanChecked<ReceiptDraft>).draft;
        expect(d.total, 113.0);
        expect(d.lineItems.single.name, 'Oil');
      },
    );
  });

  test('an AI draft with no total and no phone text is unchecked', () async {
    final p = DefaultScanPipeline(
      recognizer: _NoOcr(),
      mode: () => ReceiptExtractorMode.provider,
    );
    final o = await p.run(
      ServiceReceiptType(fake, ReceiptExtractorMode.provider),
      _input,
    );
    expect((o as ScanUnchecked<ReceiptDraft>).bestPartial, same(_draft));
  });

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

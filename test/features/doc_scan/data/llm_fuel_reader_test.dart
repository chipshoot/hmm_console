import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/fuel_llm_schema.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/llm_fuel_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

class _FakeClient implements LlmClient {
  _FakeClient(this.json);
  final Map<String, Object?>? json;
  final requests = <LlmRequest>[];
  String? purpose;

  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) async {
    requests.add(r);
    this.purpose = purpose;
    return LlmResponse(text: '{}', json: json, stopReason: LlmStopReason.end);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _sample = <String, Object?>{
  'stationName': 'Joe Gas',
  'stationAddress': '1 Main St',
  'date': '2026-11-25',
  'volume': 45.123,
  'volumeUnit': 'L',
  'unitPrice': 1.599,
  'subtotal': 72.15,
  'total': 70.95,
  'currency': 'CAD',
  'grade': 'Regular',
  'receiptNumber': '000456',
  'discounts': [
    {'label': 'Member', 'amount': -1.2},
  ],
  'profile': {
    'name': 'Joe Gas',
    'keywords': ['JOE GAS'],
    'labels': {
      'volume': ['LITRES'],
      'total': ['TOTAL'],
    },
    'priceInCents': false,
    'discountLabels': ['MEMBER'],
  },
};

ScanInput _img({bool sensitive = false}) => ScanInput(
  bytes: Uint8List.fromList([1, 2, 3]),
  contentType: 'image/png',
  sensitive: sensitive,
);

ReadContext _ctx() => ReadContext.memoised(
  mode: ReceiptExtractorMode.provider,
  ocr: () async => null,
);

void main() {
  test('is an AI reader', () {
    expect(LlmFuelReader(_FakeClient(_sample)).kind, ReaderKind.ai);
  });

  test('sends purpose receipts, fuel schema, compressed image part', () async {
    final client = _FakeClient(_sample);
    final out = Uint8List.fromList([9, 9]);
    await LlmFuelReader(
      client,
      compress: (_) async => out,
    ).read(_img(), _ctx());
    final r = client.requests.single;
    expect(client.purpose, 'receipts');
    expect(r.system, fuelLlmPrompt);
    expect(r.responseSchema, fuelLlmSchema);
    expect(r.maxTokens, 2048);
    final part = r.messages.single.parts.single as ImagePart;
    expect(part.bytes, out);
    expect(part.mimeType, 'image/jpeg');
  });

  test('a PDF becomes a document part', () async {
    final client = _FakeClient(_sample);
    final pdf = ScanInput(
      bytes: Uint8List.fromList([1]),
      contentType: 'application/pdf',
    );
    await LlmFuelReader(client, compress: (b) async => b).read(pdf, _ctx());
    expect(
      client.requests.single.messages.single.parts.single,
      isA<DocumentPart>(),
    );
  });

  test('maps fields and the profile block', () async {
    final d = (await LlmFuelReader(
      _FakeClient(_sample),
      compress: (b) async => b,
    ).read(_img(), _ctx()))!;
    expect(d.source, DraftSource.provider);
    expect(d.stationName, 'Joe Gas');
    expect(d.stationAddress, '1 Main St');
    expect(d.date, DateTime(2026, 11, 25));
    expect(d.volume, 45.123);
    expect(d.volumeUnit, VolumeUnit.litre);
    expect(d.unitPrice, 1.599);
    expect(d.subtotal, 72.15);
    expect(d.total, 70.95);
    expect(d.currency, 'CAD');
    expect(d.grade, 'Regular');
    expect(d.receiptNumber, '000456');
    expect(d.discounts.single.label, 'Member');
    expect(d.discounts.single.amount, 1.2);
    expect(d.aiProfile!.keywords, ['JOE GAS']);
    expect(d.aiProfile!.labels[FuelField.volume], ['LITRES']);
    expect(d.aiProfile!.discountLabels, ['MEMBER']);
  });

  test('a cents-per-litre price is normalised to dollars', () async {
    final d = (await LlmFuelReader(
      _FakeClient({
        ..._sample,
        'unitPrice': 159.9,
        'subtotal': null,
        'total': 72.15,
        'discounts': <Object?>[],
      }),
      compress: (b) async => b,
    ).read(_img(), _ctx()))!;
    expect(d.unitPrice, closeTo(1.599, 1e-9));
  });

  test('gal maps to gallon', () async {
    final d = (await LlmFuelReader(
      _FakeClient({..._sample, 'volumeUnit': 'gal'}),
      compress: (b) async => b,
    ).read(_img(), _ctx()))!;
    expect(d.volumeUnit, VolumeUnit.gallon);
  });

  test('sensitive input refused before any request', () async {
    final client = _FakeClient(_sample);
    var compressed = false;
    final reader = LlmFuelReader(
      client,
      compress: (b) async {
        compressed = true;
        return b;
      },
    );
    await expectLater(
      reader.read(_img(sensitive: true), _ctx()),
      throwsA(isA<LlmSensitiveRefused>()),
    );
    expect(client.requests, isEmpty);
    expect(compressed, isFalse);
  });

  test('null json throws LlmBadResponse', () async {
    await expectLater(
      LlmFuelReader(
        _FakeClient(null),
        compress: (b) async => b,
      ).read(_img(), _ctx()),
      throwsA(isA<LlmBadResponse>()),
    );
  });

  test('schema is strict: all properties required, no extras', () {
    void check(Map<String, dynamic> s) {
      if (s['type'] == 'object') {
        final props = (s['properties'] as Map).keys.toSet();
        expect(s['additionalProperties'], false);
        expect((s['required'] as List).toSet(), props);
        for (final v in (s['properties'] as Map).values) {
          check(Map<String, dynamic>.from(v as Map));
        }
      }
      final items = s['items'];
      if (items is Map) check(Map<String, dynamic>.from(items));
    }

    check(Map<String, dynamic>.from(fuelLlmSchema.schema));
  });
}

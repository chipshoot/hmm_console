import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/general_fuel_parser_reader.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/llm_fuel_reader.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/profile_fuel_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_type.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

class _Rec implements TextRecognizer {
  _Rec(this.result);
  final OcrText? result;
  @override
  Future<OcrText?> recognize(ScanInput input) async => result;
}

class _Client implements LlmClient {
  _Client(this.json);
  final Map<String, Object?> json;
  int calls = 0;

  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) async {
    calls++;
    return LlmResponse(text: '{}', json: json, stopReason: LlmStopReason.end);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _aiJson = <String, Object?>{
  'stationName': 'Joe Gas',
  'stationAddress': null,
  'date': '2026-11-25',
  'volume': 45.123,
  'volumeUnit': 'L',
  'unitPrice': 1.599,
  'subtotal': null,
  'total': 72.15,
  'currency': 'CAD',
  'grade': null,
  'receiptNumber': null,
  'discounts': <Object?>[],
  'profile': {
    'name': 'Joe Gas',
    'keywords': ['JOE GAS'],
    'labels': {
      'volume': ['LITRES'],
    },
    'priceInCents': false,
    'discountLabels': <Object?>[],
  },
};

final _input = ScanInput(
  bytes: Uint8List.fromList([1, 2, 3]),
  contentType: 'image/jpeg',
);

DefaultScanPipeline _pipeline(
  OcrText? ocr,
  ReceiptExtractorMode mode,
  List<ScanProfile> profiles,
) => DefaultScanPipeline(
  recognizer: _Rec(ocr),
  mode: () => mode,
  profiles: (_) async => profiles,
  usage: () async => const {},
);

FuelReceiptType _type(_Client c) =>
    FuelReceiptType(c, compress: (b) async => b);

void main() {
  final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);

  test('static shape', () {
    final t = _type(_Client(_aiJson));
    expect(t.id, 'fuelReceipt');
    expect(t.pagePlan.minPages, 1);
    expect(t.pagePlan.maxPages, 1);
    expect(t.sensitiveImages, isFalse);
    expect(t.aiPolicy, DocAiPolicy.allowed);
  });

  test('readers by mode', () {
    final t = _type(_Client(_aiJson));
    List<Type> types(ReceiptExtractorMode m) => [
      for (final r in t.readers(
        ReadContext.memoised(mode: m, ocr: () async => null),
      ))
        r.runtimeType,
    ];
    expect(types(ReceiptExtractorMode.onDevice), [
      ProfileFuelReader,
      GeneralFuelParserReader,
    ]);
    expect(types(ReceiptExtractorMode.provider), [
      ProfileFuelReader,
      LlmFuelReader,
      GeneralFuelParserReader,
    ]);
    expect(types(ReceiptExtractorMode.cloudAi), [
      ProfileFuelReader,
      GeneralFuelParserReader,
    ]);
  });

  test('onDevice: trusted profile passes, LLM never called', () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(costcoLike, ReceiptExtractorMode.onDevice, [
      trusted,
    ]).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(checked.via, ReaderKind.onDevice);
    expect(checked.profile?.id, 'p-costco');
    expect(checked.draft.source, DraftSource.profile);
    expect(c.calls, 0);
  });

  test('onDevice: no profile falls to the general parser', () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(
      costcoLike,
      ReceiptExtractorMode.onDevice,
      [],
    ).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(checked.draft.source, DraftSource.onDeviceParser);
    expect(checked.profile, isNull);
    expect(c.calls, 0);
  });

  test('provider: no profile gives the LLM result with aiProfile', () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(
      costcoLike,
      ReceiptExtractorMode.provider,
      [],
    ).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(checked.via, ReaderKind.ai);
    expect(checked.draft.aiProfile!.keywords, ['JOE GAS']);
    expect(c.calls, 1);
  });

  test('provider: AI cents-per-litre price arrives as \$/L', () async {
    final c = _Client({..._aiJson, 'unitPrice': 159.9});
    final out = await _pipeline(
      costcoLike,
      ReceiptExtractorMode.provider,
      [],
    ).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(checked.draft.unitPrice, closeTo(1.599, 1e-9));
  });

  test('provider: matched draft profile makes the AI run', () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(costcoLike, ReceiptExtractorMode.provider, [
      costcoLikeProfile,
    ]).run<FuelReceiptDraft>(_type(c), _input);
    expect(out, isA<ScanChecked<FuelReceiptDraft>>());
    expect(c.calls, 1);
    expect((out as ScanChecked<FuelReceiptDraft>).profile?.id, 'p-costco');
  });

  test('cloudAi: no profile falls to the general parser, LLM never called',
      () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(
      costcoLike,
      ReceiptExtractorMode.cloudAi,
      [],
    ).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(checked.draft.source, DraftSource.onDeviceParser);
    expect(c.calls, 0);
  });

  test('provider: an empty AI reply falls to the general parser', () async {
    final c = _Client({
      for (final e in _aiJson.entries)
        e.key: e.key == 'discounts'
            ? <Object?>[]
            : e.key == 'profile'
            ? e.value
            : null,
    });
    final out = await _pipeline(
      costcoLike,
      ReceiptExtractorMode.provider,
      [],
    ).run<FuelReceiptDraft>(_type(c), _input);
    final checked = out as ScanChecked<FuelReceiptDraft>;
    expect(c.calls, 1);
    expect(checked.draft.source, DraftSource.onDeviceParser);
    expect(checked.draft.volume, isNotNull);
  });

  test('onDevice: unreadable image gives ScanEmpty', () async {
    final c = _Client(_aiJson);
    final out = await _pipeline(null, ReceiptExtractorMode.onDevice, [
      trusted,
    ]).run<FuelReceiptDraft>(_type(c), _input);
    expect(out, isA<ScanEmpty<FuelReceiptDraft>>());
  });

  test(
    'provider: profile fails check, LLM passes, LLM values primary',
    () async {
      const bad = OcrText([
        'COSTCO WHOLESALE',
        'LITRES 45.123 L',
        'PRICE/L @ 9.999',
        'TOTAL 72.15',
      ]);
      final c = _Client(_aiJson);
      final out = await _pipeline(bad, ReceiptExtractorMode.provider, [
        trusted,
      ]).run<FuelReceiptDraft>(_type(c), _input);
      final checked = out as ScanChecked<FuelReceiptDraft>;
      expect(checked.via, ReaderKind.ai);
      expect(checked.draft.unitPrice, 1.599);
      expect(checked.draft.source, DraftSource.provider);
    },
  );

  test('matchedProfile is null before OCR has run', () {
    final t = _type(_Client(_aiJson));
    final ctx = ReadContext.memoised(
      mode: ReceiptExtractorMode.onDevice,
      ocr: () async => costcoLike,
      profiles: [trusted],
    );
    expect(t.matchedProfile(ctx), isNull);
  });

  test('is a ProfiledDocumentType', () {
    expect(
      _type(_Client(_aiJson)),
      isA<ProfiledDocumentType<FuelReceiptDraft>>(),
    );
  });
}

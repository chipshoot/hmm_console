import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/doc_scan/data/insurance/insurance_card_parser_reader.dart';
import 'package:hmm_console/features/doc_scan/data/insurance/llm_insurance_card_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

class _FakeClient implements LlmClient {
  _FakeClient(this.json);
  final Map<String, Object?>? json;
  String? purpose;

  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) async {
    this.purpose = purpose;
    return LlmResponse(text: '{}', json: json, stopReason: LlmStopReason.end);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ReadContext _ctx([ReceiptExtractorMode m = ReceiptExtractorMode.provider]) =>
    ReadContext.memoised(mode: m, ocr: () async => null);

final _input = ScanInput(bytes: Uint8List(4), contentType: 'image/jpeg');

Future<Uint8List> _noCompress(Uint8List b) async => b;

Map<String, Object?> _reply({String? effective, String? expiry}) => {
  'insurer': 'Maple Mutual Insurance',
  'policyNumber': 'MM-123456-01',
  'effectiveDate': effective ?? '2026-12-01',
  'expiryDate': expiry ?? '2027-12-01',
  'vin': '2T3BFREV5KW123456',
  'vehicleYear': '2019',
  'vehicleMake': 'Toyota',
  'vehicleModel': 'RAV4',
  'namedInsured': null,
};

void main() {
  test('the reply maps to a draft, through purpose insuranceCards', () async {
    final client = _FakeClient(_reply());
    final d = (await LlmInsuranceCardReader(
      client,
      compress: _noCompress,
    ).read(_input, _ctx()))!;
    expect(client.purpose, 'insuranceCards');
    expect(d.source, DraftSource.provider);
    expect(d.insurer, 'Maple Mutual Insurance');
    expect(d.policyNumber, 'MM-123456-01');
    expect(d.effectiveDate, DateTime(2026, 12, 1));
    expect(d.expiryDate, DateTime(2027, 12, 1));
    expect(d.vin, '2T3BFREV5KW123456');
    expect(d.vehicleModel, 'RAV4');
  });

  test('malformed dates become blanks', () async {
    final d = (await LlmInsuranceCardReader(
      _FakeClient(_reply(effective: 'soon', expiry: '2027-13-40')),
      compress: _noCompress,
    ).read(_input, _ctx()))!;
    expect(d.effectiveDate, isNull);
    expect(d.expiryDate, isNull);
    expect(d.policyNumber, 'MM-123456-01');
  });

  group('InsuranceCardType', () {
    final type = InsuranceCardType(_FakeClient(null));

    test('identity', () {
      expect(type.id, 'insuranceCard');
      expect(type.pagePlan.maxPages, 1);
      expect(type.sensitiveImages, isFalse);
      expect(type.aiPolicy, DocAiPolicy.allowed);
    });

    test('AI then the phone in provider mode; the phone otherwise', () {
      expect(type.readers(_ctx()).map((r) => r.runtimeType).toList(), [
        LlmInsuranceCardReader,
        InsuranceCardParserReader,
      ]);
      for (final m in [
        ReceiptExtractorMode.onDevice,
        ReceiptExtractorMode.cloudAi,
      ]) {
        expect(type.readers(_ctx(m)).map((r) => r.runtimeType).toList(), [
          InsuranceCardParserReader,
        ]);
      }
    });

    test('check and merge use the pink slip rules', () {
      expect(
        type
            .check(
              const InsuranceCardDraft(
                source: DraftSource.provider,
                policyNumber: 'A1',
              ),
            )
            .problems,
        ['noExpiryDate'],
      );
      final m = type.merge(
        const InsuranceCardDraft(source: DraftSource.provider),
        const InsuranceCardDraft(
          source: DraftSource.onDeviceParser,
          vin: '2T3BFREV5KW123456',
        ),
      );
      expect(m.vin, '2T3BFREV5KW123456');
    });
  });
}

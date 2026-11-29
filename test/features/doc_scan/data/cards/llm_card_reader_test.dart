import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/doc_scan/data/cards/card_llm_schema.dart';
import 'package:hmm_console/features/doc_scan/data/cards/llm_card_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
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

ReadContext _ctx() => ReadContext.memoised(
  mode: ReceiptExtractorMode.provider,
  ocr: () async => null,
);

final _input = ScanInput(bytes: Uint8List(4), contentType: 'image/jpeg');

Future<Uint8List> _noCompress(Uint8List b) async => b;

void main() {
  test('the reply maps to a draft', () async {
    final client = _FakeClient({
      'fullName': '王小明',
      'familyName': '王',
      'givenName': '小明',
      'englishName': 'Ming Wang',
      'organization': '北京某某科技有限公司',
      'jobTitle': '销售经理',
      'department': '市场部',
      'website': null,
      'address': '北京市海淀区中关村大街1号',
      'phones': [
        {'number': '138 0013 8000', 'kind': 'mobile'},
        {'number': '010-6253 1234', 'kind': 'work'},
        {'number': ' ', 'kind': 'work'},
      ],
      'emails': ['wang@example.cn', ''],
    });
    final d = (await LlmCardReader(
      client,
      compress: _noCompress,
    ).read(_input, _ctx()))!;
    expect(d.source, DraftSource.provider);
    expect(d.fullName, '王小明');
    expect((d.familyName, d.givenName), ('王', '小明'));
    expect(d.englishName, 'Ming Wang');
    expect(d.department, '市场部');
    expect(d.website, isNull);
    expect(d.phones, const [
      CardPhone('138 0013 8000', CardPhoneKind.mobile),
      CardPhone('010-6253 1234', CardPhoneKind.work),
    ]);
    expect(d.emails, ['wang@example.cn']);
  });

  test('the request uses the cards purpose, an image and the schema', () async {
    final client = _FakeClient({'phones': [], 'emails': []});
    await LlmCardReader(client, compress: _noCompress).read(_input, _ctx());
    expect(client.purpose, 'cards');
    final r = client.requests.single;
    expect(r.messages.single.parts.single, isA<ImagePart>());
    expect(r.responseSchema, cardLlmSchema);
    expect(r.system, cardLlmPrompt);
  });

  test('no json is a bad response', () async {
    expect(
      () => LlmCardReader(
        _FakeClient(null),
        compress: _noCompress,
      ).read(_input, _ctx()),
      throwsA(isA<LlmBadResponse>()),
    );
  });

  test('it is an AI reader', () {
    expect(LlmCardReader(_FakeClient(null)).kind, ReaderKind.ai);
  });
}

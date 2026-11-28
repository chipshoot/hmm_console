import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/page_plan.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';

class _D implements DocDraft {
  _D({this.a, this.b, this.ok = false, this.empty = false});
  final String? a;
  final String? b;
  final bool ok;
  final bool empty;
  @override
  DraftSource get draftSource => DraftSource.onDeviceParser;
  @override
  String? get rawText => null;
  @override
  bool get isEmpty => empty;
}

class _R implements DocReader<_D> {
  _R(this.name, this.kind, this.result, this.calls, {this.useOcr = false});
  final String name;
  @override
  final ReaderKind kind;
  final Object? result; // _D, null, or an exception
  final List<String> calls;
  final bool useOcr;
  final inputs = <ScanInput>[];
  @override
  Future<_D?> read(ScanInput input, ReadContext ctx) async {
    calls.add(name);
    inputs.add(input);
    if (useOcr) await ctx.ocr();
    final r = result;
    if (r is Exception) throw r;
    return r as _D?;
  }
}

class _T implements DocumentType<_D> {
  _T(this._readers, {this.aiPolicy = DocAiPolicy.allowed});
  final List<DocReader<_D>> _readers;
  @override
  final DocAiPolicy aiPolicy;
  @override
  String get id => 'fake';
  @override
  PagePlan get pagePlan => const PagePlan(minPages: 1, maxPages: 1);
  @override
  bool get sensitiveImages => false;
  @override
  List<DocReader<_D>> readers(ReadContext ctx) => _readers;
  @override
  CheckResult check(_D d) =>
      d.ok ? const CheckResult.passed() : const CheckResult.failed(['bad']);
  @override
  _D merge(_D p, _D f) => _D(a: p.a ?? f.a, b: p.b ?? f.b, ok: p.ok || f.ok);
}

class _Rec implements TextRecognizer {
  _Rec(this.result);
  final OcrText? result;
  int calls = 0;
  @override
  Future<OcrText?> recognize(ScanInput input) async {
    calls++;
    await Future<void>.delayed(Duration.zero);
    return result;
  }
}

class _PT extends _T implements ProfiledDocumentType<_D> {
  _PT(super.readers, this.profile, {this.needsOcr = false});
  final ScanProfile? profile;
  final bool needsOcr;
  @override
  ScanProfile? matchedProfile(ReadContext ctx) =>
      needsOcr && ctx.cachedOcr == null ? null : profile;
}

final _input = ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg');

void main() {
  late List<String> calls;
  late _Rec rec;
  var mode = ReceiptExtractorMode.provider;
  setUp(() {
    calls = [];
    rec = _Rec(const OcrText(['x']));
    mode = ReceiptExtractorMode.provider;
  });
  DefaultScanPipeline pipe() =>
      DefaultScanPipeline(recognizer: rec, mode: () => mode);

  test('first passing draft wins; later readers never run', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(a: '1', ok: true), calls),
      _R('b', ReaderKind.ai, _D(a: '2', ok: true), calls),
    ]);
    final o = await pipe().run(t, _input);
    expect(calls, ['a']);
    expect((o as ScanChecked<_D>).via, ReaderKind.onDevice);
    expect(o.draft.a, '1');
  });

  test('readers run in the order readers() returns', () async {
    final t = _T([
      _R('a', ReaderKind.ai, _D(a: '1'), calls),
      _R('b', ReaderKind.onDevice, _D(b: '2'), calls),
      _R('c', ReaderKind.ai, null, calls),
    ]);
    await pipe().run(t, _input);
    expect(calls, ['a', 'b', 'c']);
  });

  test(
    'never-policy type skips ai readers even if readers() returns them',
    () async {
      final t = _T([
        _R('ai', ReaderKind.ai, _D(a: '1', ok: true), calls),
        _R('dev', ReaderKind.onDevice, _D(a: '2', ok: true), calls),
      ], aiPolicy: DocAiPolicy.never);
      final o = await pipe().run(t, _input);
      expect(calls, ['dev']);
      expect((o as ScanChecked<_D>).draft.a, '2');
    },
  );

  test('never-policy forces input.sensitive true', () async {
    final r = _R('dev', ReaderKind.onDevice, _D(a: '1', ok: true), calls);
    await pipe().run(_T([r], aiPolicy: DocAiPolicy.never), _input);
    expect(r.inputs.single.sensitive, isTrue);
    final r2 = _R('dev', ReaderKind.onDevice, _D(a: '1', ok: true), calls);
    await pipe().run(_T([r2]), _input);
    expect(r2.inputs.single.sensitive, isFalse);
  });

  test('onDevice mode skips ai readers', () async {
    mode = ReceiptExtractorMode.onDevice;
    final t = _T([
      _R('ai', ReaderKind.ai, _D(a: '1', ok: true), calls),
      _R('dev', ReaderKind.onDevice, null, calls),
    ]);
    final o = await pipe().run(t, _input);
    expect(calls, ['dev']);
    expect(o, isA<ScanEmpty<_D>>());
  });

  test('failing drafts merge into best partial -> ScanUnchecked', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(a: '1'), calls),
      _R('b', ReaderKind.onDevice, _D(a: 'x', b: '2'), calls),
    ]);
    final o = await pipe().run(t, _input) as ScanUnchecked<_D>;
    expect(o.bestPartial.a, '1');
    expect(o.bestPartial.b, '2');
    expect(o.problems, ['bad']);
  });

  test('a later passing draft is merged with the earlier partial', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(a: '1'), calls),
      _R('b', ReaderKind.ai, _D(b: '2', ok: true), calls),
    ]);
    final o = await pipe().run(t, _input) as ScanChecked<_D>;
    expect(o.draft.a, '1');
    expect(o.draft.b, '2');
    expect(o.via, ReaderKind.ai);
  });

  test('all null -> ScanEmpty', () async {
    final t = _T([_R('a', ReaderKind.onDevice, null, calls)]);
    expect(await pipe().run(t, _input), isA<ScanEmpty<_D>>());
  });

  test('isEmpty drafts count as null', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(empty: true, ok: true), calls),
    ]);
    expect(await pipe().run(t, _input), isA<ScanEmpty<_D>>());
    expect(calls, ['a']);
  });

  test('LlmConsentRequired from a reader propagates unchanged', () async {
    final t = _T([_R('a', ReaderKind.ai, const LlmConsentRequired(), calls)]);
    await expectLater(
      pipe().run(t, _input),
      throwsA(isA<LlmConsentRequired>()),
    );
  });

  test('OCR runs once however many readers ask', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(a: '1'), calls, useOcr: true),
      _R('b', ReaderKind.onDevice, _D(b: '1'), calls, useOcr: true),
      _R('c', ReaderKind.onDevice, null, calls, useOcr: true),
    ]);
    await pipe().run(t, _input);
    expect(rec.calls, 1);
  });

  test(
    'null OCR is memoised too, and concurrent calls share one run',
    () async {
      rec = _Rec(null);
      final ctx = ReadContext.memoised(
        mode: ReceiptExtractorMode.onDevice,
        ocr: () => rec.recognize(_input),
      );
      final r = await Future.wait([ctx.ocr(), ctx.ocr()]);
      await ctx.ocr();
      expect(r, [null, null]);
      expect(rec.calls, 1);
      expect(ctx.cachedOcr, isNull);
    },
  );

  test('outcome carries the cached OCR text', () async {
    final t = _T([
      _R('a', ReaderKind.onDevice, _D(a: '1', ok: true), calls, useOcr: true),
    ]);
    final o = await pipe().run(t, _input);
    expect(o.ocr!.lines, ['x']);
    final e = await pipe().run(
      _T([_R('a', ReaderKind.onDevice, null, calls)]),
      _input,
    );
    expect(e.ocr, isNull);
  });

  test('ProfiledDocumentType puts matchedProfile on the outcome', () async {
    const prof = ScanProfile(
      id: 'p1',
      docType: 'fake',
      name: 'P',
      matchKeywords: ['X'],
      fields: {},
    );
    final ok = await pipe().run(
      _PT([_R('a', ReaderKind.onDevice, _D(a: '1', ok: true), calls)], prof),
      _input,
    );
    expect((ok as ScanChecked<_D>).profile, prof);
    final bad = await pipe().run(
      _PT([_R('a', ReaderKind.onDevice, _D(a: '1'), calls)], prof),
      _input,
    );
    expect((bad as ScanUnchecked<_D>).profile, prof);
    final plain = await pipe().run(
      _T([_R('a', ReaderKind.onDevice, _D(a: '1', ok: true), calls)]),
      _input,
    );
    expect((plain as ScanChecked<_D>).profile, isNull);
  });

  test('matchedProfile is read after readers ran (needs cachedOcr)', () async {
    const prof = ScanProfile(
      id: 'p1',
      docType: 'fake',
      name: 'P',
      matchKeywords: ['X'],
      fields: {},
    );
    final o = await pipe().run(
      _PT(
        [
          _R(
            'a',
            ReaderKind.onDevice,
            _D(a: '1', ok: true),
            calls,
            useOcr: true,
          ),
        ],
        prof,
        needsOcr: true,
      ),
      _input,
    );
    expect((o as ScanChecked<_D>).profile, prof);
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/profile_fuel_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

final _input = ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg');

ReadContext _ctx(
  OcrText? text,
  List<ScanProfile> profiles, {
  ReceiptExtractorMode mode = ReceiptExtractorMode.onDevice,
}) =>
    ReadContext.memoised(mode: mode, ocr: () async => text, profiles: profiles);

void main() {
  final reader = ProfileFuelReader();
  final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);

  test('is an on-device reader', () {
    expect(reader.kind, ReaderKind.onDevice);
  });

  test('trusted match parses with source profile and profileId', () async {
    final d = (await reader.read(_input, _ctx(costcoLike, [trusted])))!;
    expect(d.source, DraftSource.profile);
    expect(d.profileId, 'p-costco');
    expect(d.volume, 45.123);
    expect(d.unitPrice, 1.599);
  });

  test('cents price is replaced by the accepted per-litre price', () async {
    final p = petroLikeProfile.copyWith(
      priceInCents: false,
      status: ProfileStatus.trusted,
    );
    final d = (await reader.read(_input, _ctx(petroLike, [p])))!;
    expect(d.unitPrice, closeTo(1.599, 1e-9));
  });

  test('draft match in provider mode returns null so the AI runs', () async {
    final d = await reader.read(
      _input,
      _ctx(costcoLike, [
        costcoLikeProfile,
      ], mode: ReceiptExtractorMode.provider),
    );
    expect(d, isNull);
  });

  test('draft match in onDevice mode returns the draft', () async {
    final d = await reader.read(_input, _ctx(costcoLike, [costcoLikeProfile]));
    expect(d, isNotNull);
    expect(d!.profileId, 'p-costco');
  });

  test('trusted match in provider mode still reads', () async {
    final d = await reader.read(
      _input,
      _ctx(costcoLike, [trusted], mode: ReceiptExtractorMode.provider),
    );
    expect(d, isNotNull);
  });

  test('no match returns null', () async {
    expect(await reader.read(_input, _ctx(petroLike, [trusted])), isNull);
  });

  test('OCR null returns null', () async {
    expect(await reader.read(_input, _ctx(null, [trusted])), isNull);
  });
}

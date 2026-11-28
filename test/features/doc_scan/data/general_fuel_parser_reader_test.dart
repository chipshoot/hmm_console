import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/general_fuel_parser_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_checks.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

final _input = ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg');

ReadContext _ctx(OcrText? text) => ReadContext.memoised(
  mode: ReceiptExtractorMode.onDevice,
  ocr: () async => text,
);

void main() {
  final reader = GeneralFuelParserReader();

  test('is an on-device reader', () {
    expect(reader.kind, ReaderKind.onDevice);
  });

  test('costcoLike: volume, price, subtotal, total, discount, grade, receipt # '
      'pass fuelChecks', () async {
    final d = (await reader.read(_input, _ctx(costcoLike)))!;
    expect(d.source, DraftSource.onDeviceParser);
    expect(d.stationName, 'COSTCO WHOLESALE');
    expect(d.date, DateTime(2026, 11, 25, 14, 32));
    expect(d.volume, 45.123);
    expect(d.volumeUnit, VolumeUnit.litre);
    expect(d.unitPrice, 1.599);
    expect(d.subtotal, 72.15);
    expect(d.total, 70.95);
    expect(d.grade, 'REGULAR');
    expect(d.receiptNumber, '000456');
    expect(d.discounts.single.amount, 1.20);
    expect(fuelChecks(d).result.passed, isTrue);
  });

  test('petroLike: cents/L price accepted as 1.599 via the check', () async {
    final d = (await reader.read(_input, _ctx(petroLike)))!;
    expect(d.volume, 40.0);
    expect(d.total, 63.96);
    expect(d.subtotal, isNull);
    expect(d.grade, 'REG');
    expect(d.receiptNumber, '778899');
    expect(d.unitPrice, closeTo(1.599, 1e-9));
    expect(fuelChecks(d).result.passed, isTrue);
  });

  test('gallon marker sets the gallon unit', () async {
    const text = OcrText(['SHELL', 'GALLONS 10.500 GAL', 'TOTAL 40.00']);
    final d = (await reader.read(_input, _ctx(text)))!;
    expect(d.volumeUnit, VolumeUnit.gallon);
    expect(d.volume, 10.5);
  });

  test(
    'combined line with a cents price: volume before @, price after',
    () async {
      final d = (await reader.read(_input, _ctx(combinedCentsLike)))!;
      expect(d.volume, 45.123);
      expect(d.volumeUnit, VolumeUnit.litre);
      expect(d.unitPrice, closeTo(1.599, 1e-9));
      expect(d.total, 72.15);
      expect(fuelChecks(d).result.passed, isTrue);
    },
  );

  test(
    'combined line with a dollar price: volume before @, price after',
    () async {
      final d = (await reader.read(_input, _ctx(combinedDollarsLike)))!;
      expect(d.volume, 45.123);
      expect(d.unitPrice, closeTo(1.599, 1e-9));
      expect(fuelChecks(d).result.passed, isTrue);
    },
  );

  test('a cents-marked price is divided even when no check can run', () async {
    final d = (await reader.read(_input, _ctx(centsNoAmountLike)))!;
    expect(fuelChecks(d).result.passed, isFalse);
    expect(d.unitPrice, closeTo(1.599, 1e-9));
  });

  test('OCR null (PDF or unreadable) returns null', () async {
    expect(await reader.read(_input, _ctx(null)), isNull);
  });

  test('no fuel lines returns null', () async {
    expect(await reader.read(_input, _ctx(noHeader)), isNull);
  });
}
